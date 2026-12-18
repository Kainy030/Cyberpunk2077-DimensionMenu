#include "LanguageFiles.hpp"

#include <RED4ext/RED4ext.hpp>
#include <RED4ext/Scripting/Stack.hpp>

namespace
{
void GetLanguageCount(RED4ext::IScriptable*, RED4ext::CStackFrame* frame, int32_t* result, const RED4ext::rtti::IType*)
{
    frame->code++;
    if (result) {
        *result = DimensionMenuNative::GetLanguageCount();
    }
}

void GetLanguageFileName(RED4ext::IScriptable*, RED4ext::CStackFrame* frame, RED4ext::CString* result,
                         const RED4ext::rtti::IType*)
{
    int32_t index = 0;
    RED4ext::GetParameter(frame, &index);
    frame->code++;
    if (result) {
        *result = RED4ext::CString(DimensionMenuNative::GetLanguageFileName(index));
    }
}

void GetLanguageName(RED4ext::IScriptable*, RED4ext::CStackFrame* frame, RED4ext::CString* result,
                     const RED4ext::rtti::IType*)
{
    RED4ext::CString fileName;
    RED4ext::GetParameter(frame, &fileName);
    frame->code++;
    if (result) {
        *result = RED4ext::CString(DimensionMenuNative::GetLanguageName(fileName.c_str()));
    }
}

void GetLanguageText(RED4ext::IScriptable*, RED4ext::CStackFrame* frame, RED4ext::CString* result,
                     const RED4ext::rtti::IType*)
{
    RED4ext::CString fileName;
    RED4ext::CString key;
    RED4ext::GetParameter(frame, &fileName);
    RED4ext::GetParameter(frame, &key);
    frame->code++;
    if (result) {
        *result = RED4ext::CString(DimensionMenuNative::GetLanguageText(fileName.c_str(), key.c_str()));
    }
}

void CreateLanguageTemplate(RED4ext::IScriptable*, RED4ext::CStackFrame* frame, RED4ext::CString* result,
                            const RED4ext::rtti::IType*)
{
    frame->code++;
    if (result) {
        *result = RED4ext::CString(DimensionMenuNative::CreateLanguageTemplate());
    }
}

void RegisterNativeFunctions()
{
    auto rtti = RED4ext::CRTTISystem::Get();
    RED4ext::CBaseFunction::Flags flags = {.isNative = true, .isStatic = true};

    auto languageCount = RED4ext::CGlobalFunction::Create(
        "DimensionMenuGetLanguageCount", "DimensionMenuGetLanguageCount", &GetLanguageCount);
    languageCount->flags = flags;
    languageCount->SetReturnType("Int32");
    rtti->RegisterFunction(languageCount);

    auto languageFileName = RED4ext::CGlobalFunction::Create(
        "DimensionMenuGetLanguageFileName", "DimensionMenuGetLanguageFileName", &GetLanguageFileName);
    languageFileName->flags = flags;
    languageFileName->SetReturnType("String");
    languageFileName->AddParam("Int32", "index");
    rtti->RegisterFunction(languageFileName);

    auto languageName = RED4ext::CGlobalFunction::Create(
        "DimensionMenuGetLanguageName", "DimensionMenuGetLanguageName", &GetLanguageName);
    languageName->flags = flags;
    languageName->SetReturnType("String");
    languageName->AddParam("String", "fileName");
    rtti->RegisterFunction(languageName);

    auto languageText = RED4ext::CGlobalFunction::Create(
        "DimensionMenuGetLanguageText", "DimensionMenuGetLanguageText", &GetLanguageText);
    languageText->flags = flags;
    languageText->SetReturnType("String");
    languageText->AddParam("String", "fileName");
    languageText->AddParam("String", "key");
    rtti->RegisterFunction(languageText);

    auto createLanguageTemplate = RED4ext::CGlobalFunction::Create(
        "DimensionMenuCreateLanguageTemplate", "DimensionMenuCreateLanguageTemplate", &CreateLanguageTemplate);
    createLanguageTemplate->flags = flags;
    createLanguageTemplate->SetReturnType("String");
    rtti->RegisterFunction(createLanguageTemplate);
}
} // namespace

RED4EXT_C_EXPORT bool RED4EXT_CALL Main(RED4ext::v1::PluginHandle, RED4ext::v1::EMainReason reason,
                                        const RED4ext::v1::Sdk*)
{
    if (reason == RED4ext::v1::EMainReason::Load) {
        auto rtti = RED4ext::CRTTISystem::Get();
        rtti->AddPostRegisterCallback(RegisterNativeFunctions);
    }
    return true;
}

RED4EXT_C_EXPORT void RED4EXT_CALL Query(RED4ext::v1::PluginInfo* info)
{
    info->name = L"DimensionMenu.Native";
    info->author = L"Dimension Menu";
    info->version = RED4EXT_V1_SEMVER(1, 0, 0);
    info->runtime = RED4EXT_V1_RUNTIME_VERSION_2_51;
    info->sdk = RED4EXT_V1_SDK_VERSION_CURRENT;
}

RED4EXT_C_EXPORT uint32_t RED4EXT_CALL Supports()
{
    return RED4EXT_API_VERSION_1;
}
