#pragma once

#include <cstdint>
#include <string>

namespace DimensionMenuNative
{
inline constexpr char BuiltInEnglishFileName[] = "@builtin-en";

int32_t GetLanguageCount();
std::string GetLanguageFileName(int32_t index);
std::string GetLanguageName(const std::string& fileName);
std::string GetLanguageText(const std::string& fileName, const std::string& key);
std::string CreateLanguageTemplate();
} // namespace DimensionMenuNative
