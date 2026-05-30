#include <windows.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>

int WINAPI WinMain(HINSTANCE hInstance, HINSTANCE hPrevInstance, LPSTR lpCmdLine, int nCmdShow) {
    char exePath[MAX_PATH];
    if (GetModuleFileName(NULL, exePath, MAX_PATH) == 0) {
        MessageBox(NULL, "Failed to get current executable path.", "RubyDiver Launcher Error", MB_ICONERROR);
        return 1;
    }

    // Extract the directory where RubyDiver.exe is located
    char* lastBackslash = strrchr(exePath, '\\');
    if (lastBackslash != NULL) {
        *lastBackslash = '\0';
    } else {
        MessageBox(NULL, "Failed to parse executable directory.", "RubyDiver Launcher Error", MB_ICONERROR);
        return 1;
    }

    // Check if debug.txt exists in the application directory, or if --debug is in command line
    char debugFilePath[MAX_PATH];
    snprintf(debugFilePath, sizeof(debugFilePath), "%s\\debug.txt", exePath);
    
    BOOL isDebug = FALSE;
    DWORD debugFileAttrs = GetFileAttributes(debugFilePath);
    if (debugFileAttrs != INVALID_FILE_ATTRIBUTES && !(debugFileAttrs & FILE_ATTRIBUTE_DIRECTORY)) {
        isDebug = TRUE;
    }
    if (lpCmdLine && strstr(lpCmdLine, "--debug") != NULL) {
        isDebug = TRUE;
    }

    // Construct absolute paths for Ruby and app resources
    char rubyExePath[MAX_PATH];
    char scriptPath[MAX_PATH];
    char gemPath[MAX_PATH];
    char rubyBinPath[MAX_PATH];

    if (isDebug) {
        snprintf(rubyExePath, sizeof(rubyExePath), "%s\\ruby\\bin\\ruby.exe", exePath);
    } else {
        snprintf(rubyExePath, sizeof(rubyExePath), "%s\\ruby\\bin\\rubyw.exe", exePath);
    }
    
    snprintf(scriptPath, sizeof(scriptPath), "%s\\app\\bin\\ruby-diver", exePath);
    snprintf(gemPath, sizeof(gemPath), "%s\\app\\vendor\\bundle\\ruby\\3.2.0", exePath);
    snprintf(rubyBinPath, sizeof(rubyBinPath), "%s\\ruby\\bin", exePath);

    // Set stand-alone Gem environment variables to absolute paths
    SetEnvironmentVariable("GEM_HOME", gemPath);
    SetEnvironmentVariable("GEM_PATH", gemPath);

    // Append ruby\bin to the front of the PATH variable so dynamic DLL loads (like libui.dll) resolve correctly
    char* oldPath = getenv("PATH");
    if (oldPath != NULL) {
        size_t newPathLen = strlen(rubyBinPath) + 1 + strlen(oldPath) + 1;
        char* newPath = (char*)malloc(newPathLen);
        if (newPath != NULL) {
            snprintf(newPath, newPathLen, "%s;%s", rubyBinPath, oldPath);
            SetEnvironmentVariable("PATH", newPath);
            free(newPath);
        }
    } else {
        SetEnvironmentVariable("PATH", rubyBinPath);
    }

    // Verify Ruby interpreter exists
    DWORD rubyAttrs = GetFileAttributes(rubyExePath);
    if (rubyAttrs == INVALID_FILE_ATTRIBUTES || (rubyAttrs & FILE_ATTRIBUTE_DIRECTORY)) {
        char errMsg[MAX_PATH + 150];
        snprintf(errMsg, sizeof(errMsg), "Ruby interpreter not found at:\n%s\n\nPlease reinstall the application.", rubyExePath);
        MessageBox(NULL, errMsg, "RubyDiver Launcher Error", MB_ICONERROR);
        return 1;
    }

    // Verify entry script exists
    DWORD scriptAttrs = GetFileAttributes(scriptPath);
    if (scriptAttrs == INVALID_FILE_ATTRIBUTES || (scriptAttrs & FILE_ATTRIBUTE_DIRECTORY)) {
        char errMsg[MAX_PATH + 150];
        snprintf(errMsg, sizeof(errMsg), "Application entry point not found at:\n%s\n\nPlease reinstall the application.", scriptPath);
        MessageBox(NULL, errMsg, "RubyDiver Launcher Error", MB_ICONERROR);
        return 1;
    }

    // Construct command line: "ruby_path" "script_path" [arguments]
    char cmdLine[MAX_PATH * 3 + 100];
    if (lpCmdLine && strlen(lpCmdLine) > 0) {
        snprintf(cmdLine, sizeof(cmdLine), "\"%s\" \"%s\" %s", rubyExePath, scriptPath, lpCmdLine);
    } else {
        snprintf(cmdLine, sizeof(cmdLine), "\"%s\" \"%s\"", rubyExePath, scriptPath);
    }

    STARTUPINFO si;
    PROCESS_INFORMATION pi;
    ZeroMemory(&si, sizeof(si));
    si.cb = sizeof(si);
    
    si.dwFlags = STARTF_USESHOWWINDOW;
    if (isDebug) {
        si.wShowWindow = SW_SHOW;
    } else {
        si.wShowWindow = SW_HIDE;
    }

    ZeroMemory(&pi, sizeof(pi));

    DWORD creationFlags = 0;
    if (!isDebug) {
        creationFlags = CREATE_NO_WINDOW;
    }

    // Launch Ruby process with application directory as working directory
    BOOL success = CreateProcess(
        rubyExePath,    // Application Name
        cmdLine,        // Command Line
        NULL,           // Process Attributes
        NULL,           // Thread Attributes
        FALSE,          // Inherit Handles
        creationFlags,  // Creation Flags
        NULL,           // Environment (NULL inherits variables including our PATH/GEM_HOME/GEM_PATH updates)
        exePath,        // Working Directory (essential!)
        &si,            // Startup Info
        &pi             // Process Info
    );

    if (!success) {
        char errMsg[512];
        snprintf(errMsg, sizeof(errMsg), "Failed to launch application process.\nCreateProcess Error Code: %lu\n\nCommand line tried:\n%s", GetLastError(), cmdLine);
        MessageBox(NULL, errMsg, "RubyDiver Launcher Error", MB_ICONERROR);
        return 1;
    }

    // If in debug mode, wait for the child process to exit so the console window persists
    if (isDebug) {
        WaitForSingleObject(pi.hProcess, INFINITE);
    }

    CloseHandle(pi.hProcess);
    CloseHandle(pi.hThread);

    return 0;
}
