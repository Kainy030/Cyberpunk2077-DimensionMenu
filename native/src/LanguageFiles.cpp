#include "LanguageFiles.hpp"

#include <Windows.h>

#include <algorithm>
#include <cctype>
#include <filesystem>
#include <fstream>
#include <map>
#include <mutex>
#include <optional>
#include <sstream>
#include <string_view>
#include <system_error>
#include <unordered_map>
#include <vector>

namespace DimensionMenuNative
{
namespace
{
using TranslationMap = std::map<std::string, std::string>;

constexpr size_t MaxLanguageFileSize = 64 * 1024;

const TranslationMap& EnglishStrings()
{
    static const TranslationMap strings{
        {"coordinate_input.number_outside_bounds", "Number outside screen bounds."},
        {"coordinate_input.set_x", "Set X-coordinate"},
        {"coordinate_input.set_y", "Set Y-coordinate"},
        {"language.already_exists", "New-Language.json already exists. Rename it first."},
        {"language.builtin_name", "English (built-in)"},
        {"language.create_failed", "Could not create the language template."},
        {"language.created", "Language template created."},
        {"menu.gui_settings", "GUI Settings"},
        {"menu.title", "Dimension"},
        {"settings.create_language", "Create a New-Language.json"},
        {"settings.language", "Language"},
        {"settings.title", "GUI Settings"},
        {"settings.x_coordinate", "X-coordinate"},
        {"settings.y_coordinate", "Y-coordinate"},
    };
    return strings;
}

std::filesystem::path GetLanguageDirectory()
{
    HMODULE pluginModule = nullptr;
    const auto moduleAddress = reinterpret_cast<LPCWSTR>(&GetLanguageDirectory);
    const auto flags = GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT;
    if (GetModuleHandleExW(flags, moduleAddress, &pluginModule) == 0) {
        return std::filesystem::current_path() / L"mods" / L"DimensionMenu" / L"Language";
    }

    std::wstring modulePath(32768, L'\0');
    const auto pathLength = GetModuleFileNameW(pluginModule, modulePath.data(), static_cast<DWORD>(modulePath.size()));
    if (pathLength == 0 || pathLength >= modulePath.size()) {
        return std::filesystem::current_path() / L"mods" / L"DimensionMenu" / L"Language";
    }

    modulePath.resize(pathLength);
    const auto gameRoot = std::filesystem::path(modulePath)
                              .parent_path()
                              .parent_path()
                              .parent_path()
                              .parent_path();
    return gameRoot / L"mods" / L"DimensionMenu" / L"Language";
}

bool EnsureLanguageDirectory(const std::filesystem::path& directory)
{
    std::error_code error;
    std::filesystem::create_directories(directory, error);
    return !error && std::filesystem::is_directory(directory, error) && !error;
}

bool IsSupportedFileName(const std::string& fileName)
{
    if (fileName.empty() || fileName.size() > 128 || fileName == "." || fileName == "..") {
        return false;
    }

    if (fileName.size() <= 5 || fileName.substr(fileName.size() - 5) != ".json") {
        return false;
    }

    return std::all_of(fileName.begin(), fileName.end(), [](unsigned char character) {
        return std::isalnum(character) != 0 || character == '-' || character == '_' || character == '.';
    });
}

void SkipWhitespace(std::string_view input, size_t& position)
{
    while (position < input.size() && std::isspace(static_cast<unsigned char>(input[position])) != 0) {
        ++position;
    }
}

int HexValue(char character)
{
    if (character >= '0' && character <= '9') {
        return character - '0';
    }
    if (character >= 'a' && character <= 'f') {
        return character - 'a' + 10;
    }
    if (character >= 'A' && character <= 'F') {
        return character - 'A' + 10;
    }
    return -1;
}

bool ReadHexCodeUnit(std::string_view input, size_t& position, uint16_t& codeUnit)
{
    if (position + 4 > input.size()) {
        return false;
    }

    uint16_t value = 0;
    for (int index = 0; index < 4; ++index) {
        const auto digit = HexValue(input[position++]);
        if (digit < 0) {
            return false;
        }
        value = static_cast<uint16_t>((value << 4) | digit);
    }

    codeUnit = value;
    return true;
}

void AppendUtf8(std::string& output, uint32_t codePoint)
{
    if (codePoint <= 0x7F) {
        output.push_back(static_cast<char>(codePoint));
    } else if (codePoint <= 0x7FF) {
        output.push_back(static_cast<char>(0xC0 | (codePoint >> 6)));
        output.push_back(static_cast<char>(0x80 | (codePoint & 0x3F)));
    } else if (codePoint <= 0xFFFF) {
        output.push_back(static_cast<char>(0xE0 | (codePoint >> 12)));
        output.push_back(static_cast<char>(0x80 | ((codePoint >> 6) & 0x3F)));
        output.push_back(static_cast<char>(0x80 | (codePoint & 0x3F)));
    } else {
        output.push_back(static_cast<char>(0xF0 | (codePoint >> 18)));
        output.push_back(static_cast<char>(0x80 | ((codePoint >> 12) & 0x3F)));
        output.push_back(static_cast<char>(0x80 | ((codePoint >> 6) & 0x3F)));
        output.push_back(static_cast<char>(0x80 | (codePoint & 0x3F)));
    }
}

bool ReadJsonString(std::string_view input, size_t& position, std::string& value)
{
    if (position >= input.size() || input[position] != '"') {
        return false;
    }
    ++position;

    while (position < input.size()) {
        const auto character = input[position++];
        if (character == '"') {
            return true;
        }
        if (static_cast<unsigned char>(character) < 0x20) {
            return false;
        }
        if (character != '\\') {
            value.push_back(character);
            continue;
        }

        if (position >= input.size()) {
            return false;
        }

        switch (input[position++]) {
        case '"':
            value.push_back('"');
            break;
        case '\\':
            value.push_back('\\');
            break;
        case '/':
            value.push_back('/');
            break;
        case 'b':
            value.push_back('\b');
            break;
        case 'f':
            value.push_back('\f');
            break;
        case 'n':
            value.push_back('\n');
            break;
        case 'r':
            value.push_back('\r');
            break;
        case 't':
            value.push_back('\t');
            break;
        case 'u': {
            uint16_t first = 0;
            if (!ReadHexCodeUnit(input, position, first)) {
                return false;
            }

            uint32_t codePoint = first;
            if (first >= 0xD800 && first <= 0xDBFF) {
                if (position + 2 > input.size() || input[position] != '\\' || input[position + 1] != 'u') {
                    return false;
                }
                position += 2;
                uint16_t second = 0;
                if (!ReadHexCodeUnit(input, position, second) || second < 0xDC00 || second > 0xDFFF) {
                    return false;
                }
                codePoint = 0x10000 + ((static_cast<uint32_t>(first) - 0xD800) << 10) + (second - 0xDC00);
            } else if (first >= 0xDC00 && first <= 0xDFFF) {
                return false;
            }

            AppendUtf8(value, codePoint);
            break;
        }
        default:
            return false;
        }
    }

    return false;
}

std::optional<TranslationMap> ParseLanguageJson(std::string content)
{
    if (content.size() >= 3 &&
        static_cast<unsigned char>(content[0]) == 0xEF &&
        static_cast<unsigned char>(content[1]) == 0xBB &&
        static_cast<unsigned char>(content[2]) == 0xBF) {
        content.erase(0, 3);
    }

    const std::string_view input(content);
    size_t position = 0;
    SkipWhitespace(input, position);
    if (position >= input.size() || input[position++] != '{') {
        return std::nullopt;
    }

    TranslationMap values;
    SkipWhitespace(input, position);
    if (position < input.size() && input[position] == '}') {
        ++position;
    } else {
        while (position < input.size()) {
            std::string key;
            std::string value;
            if (!ReadJsonString(input, position, key)) {
                return std::nullopt;
            }
            SkipWhitespace(input, position);
            if (position >= input.size() || input[position++] != ':') {
                return std::nullopt;
            }
            SkipWhitespace(input, position);
            if (!ReadJsonString(input, position, value)) {
                return std::nullopt;
            }

            values.insert_or_assign(std::move(key), std::move(value));
            SkipWhitespace(input, position);
            if (position >= input.size()) {
                return std::nullopt;
            }

            const auto separator = input[position++];
            if (separator == '}') {
                break;
            }
            if (separator != ',') {
                return std::nullopt;
            }
            SkipWhitespace(input, position);
        }
    }

    SkipWhitespace(input, position);
    if (position != input.size()) {
        return std::nullopt;
    }
    return values;
}

struct CachedLanguage
{
    std::filesystem::file_time_type modifiedTime;
    uintmax_t fileSize;
    TranslationMap values;
};

std::mutex g_languageCacheMutex;
std::unordered_map<std::string, CachedLanguage> g_languageCache;

std::optional<CachedLanguage> ReadLanguageFile(const std::string& fileName)
{
    if (!IsSupportedFileName(fileName)) {
        return std::nullopt;
    }

    const auto directory = GetLanguageDirectory();
    const auto path = directory / std::filesystem::path(fileName);
    std::error_code error;
    const auto fileSize = std::filesystem::file_size(path, error);
    if (error || fileSize == 0 || fileSize > MaxLanguageFileSize) {
        return std::nullopt;
    }
    const auto modifiedTime = std::filesystem::last_write_time(path, error);
    if (error) {
        return std::nullopt;
    }

    {
        std::lock_guard lock(g_languageCacheMutex);
        const auto cached = g_languageCache.find(fileName);
        if (cached != g_languageCache.end() &&
            cached->second.modifiedTime == modifiedTime &&
            cached->second.fileSize == fileSize) {
            return cached->second;
        }
    }

    std::ifstream stream(path, std::ios::binary);
    if (!stream) {
        return std::nullopt;
    }

    std::string content(static_cast<size_t>(fileSize), '\0');
    stream.read(content.data(), static_cast<std::streamsize>(content.size()));
    if (!stream || static_cast<uintmax_t>(stream.gcount()) != fileSize) {
        return std::nullopt;
    }

    auto values = ParseLanguageJson(std::move(content));
    if (!values) {
        return std::nullopt;
    }

    CachedLanguage language{modifiedTime, fileSize, std::move(*values)};
    {
        std::lock_guard lock(g_languageCacheMutex);
        g_languageCache.insert_or_assign(fileName, language);
    }
    return language;
}

std::vector<std::string> GetUserLanguageFiles()
{
    std::vector<std::string> files;
    const auto directory = GetLanguageDirectory();
    if (!EnsureLanguageDirectory(directory)) {
        return files;
    }

    std::error_code error;
    for (std::filesystem::directory_iterator iterator(directory, error), end; !error && iterator != end;
         iterator.increment(error)) {
        std::error_code entryError;
        if (!iterator->is_regular_file(entryError) || entryError) {
            continue;
        }

        const auto fileName = iterator->path().filename().string();
        if (IsSupportedFileName(fileName) && ReadLanguageFile(fileName)) {
            files.push_back(fileName);
        }
    }

    std::sort(files.begin(), files.end());
    return files;
}

std::string EscapeJsonString(const std::string& value)
{
    std::string escaped;
    escaped.reserve(value.size());
    for (const auto character : value) {
        switch (character) {
        case '"':
            escaped += "\\\"";
            break;
        case '\\':
            escaped += "\\\\";
            break;
        case '\b':
            escaped += "\\b";
            break;
        case '\f':
            escaped += "\\f";
            break;
        case '\n':
            escaped += "\\n";
            break;
        case '\r':
            escaped += "\\r";
            break;
        case '\t':
            escaped += "\\t";
            break;
        default:
            escaped.push_back(character);
            break;
        }
    }
    return escaped;
}

std::string MakeLanguageTemplate()
{
    std::ostringstream output;
    output << "{\n  \"languageName\": \"English\",\n  \"languageCode\": \"en\"";
    for (const auto& [key, value] : EnglishStrings()) {
        output << ",\n  \"" << EscapeJsonString(key) << "\": \"" << EscapeJsonString(value) << "\"";
    }
    output << "\n}\n";
    return output.str();
}
} // namespace

int32_t GetLanguageCount()
{
    const auto userFiles = GetUserLanguageFiles();
    return static_cast<int32_t>(userFiles.size() + 1);
}

std::string GetLanguageFileName(int32_t index)
{
    if (index <= 0) {
        return BuiltInEnglishFileName;
    }

    const auto userFiles = GetUserLanguageFiles();
    const auto userIndex = static_cast<size_t>(index - 1);
    return userIndex < userFiles.size() ? userFiles[userIndex] : std::string{};
}

std::string GetLanguageName(const std::string& fileName)
{
    if (fileName == BuiltInEnglishFileName) {
        return GetLanguageText(fileName, "language.builtin_name");
    }

    const auto language = ReadLanguageFile(fileName);
    if (language) {
        const auto name = language->values.find("languageName");
        if (name != language->values.end() && !name->second.empty()) {
            return name->second;
        }
    }

    if (IsSupportedFileName(fileName)) {
        return std::filesystem::path(fileName).stem().string();
    }
    return GetLanguageText(BuiltInEnglishFileName, "language.builtin_name");
}

std::string GetLanguageText(const std::string& fileName, const std::string& key)
{
    if (fileName != BuiltInEnglishFileName) {
        const auto language = ReadLanguageFile(fileName);
        if (language) {
            const auto value = language->values.find(key);
            if (value != language->values.end() && value->second.find_first_not_of(" \t\r\n\f\v") != std::string::npos) {
                return value->second;
            }
        }
    }

    const auto fallback = EnglishStrings().find(key);
    return fallback != EnglishStrings().end() ? fallback->second : std::string{};
}

std::string CreateLanguageTemplate()
{
    const auto directory = GetLanguageDirectory();
    if (!EnsureLanguageDirectory(directory)) {
        return "language.create_failed";
    }

    constexpr char fileName[] = "New-Language.json";
    const auto path = directory / fileName;
    const auto content = MakeLanguageTemplate();
    const auto file = CreateFileW(path.c_str(), GENERIC_WRITE | DELETE, 0, nullptr, CREATE_NEW,
                                  FILE_ATTRIBUTE_NORMAL, nullptr);
    if (file == INVALID_HANDLE_VALUE) {
        const auto error = GetLastError();
        if (error == ERROR_FILE_EXISTS || error == ERROR_ALREADY_EXISTS) {
            return "language.already_exists";
        }
        return "language.create_failed";
    }

    DWORD written = 0;
    if (!WriteFile(file, content.data(), static_cast<DWORD>(content.size()), &written, nullptr) ||
        written != content.size() || !FlushFileBuffers(file)) {
        FILE_DISPOSITION_INFO discard{TRUE};
        SetFileInformationByHandle(file, FileDispositionInfo, &discard, sizeof(discard));
        CloseHandle(file);
        return "language.create_failed";
    }
    CloseHandle(file);

    std::lock_guard lock(g_languageCacheMutex);
    g_languageCache.erase(fileName);
    return "language.created";
}
} // namespace DimensionMenuNative
