#include <windows.h>
#include <unistd.h>
#include <stdlib.h>

int WINAPI WinMain(HINSTANCE hInstance, HINSTANCE hPrevInstance, LPSTR lpCmdLine, int nCmdShow) {
    // Set stand-alone Gem environment variables relative to execution directory
    SetEnvironmentVariable("GEM_HOME", "app\\vendor\\bundle\\ruby\\3.2.0");
    SetEnvironmentVariable("GEM_PATH", "app\\vendor\\bundle\\ruby\\3.2.0");
    
    // Execute rubyw.exe pointing to the entry point and hide console window
    ShellExecute(NULL, "open", "ruby\\bin\\rubyw.exe", "app\\bin\\ruby-diver", NULL, SW_HIDE);
    return 0;
}
