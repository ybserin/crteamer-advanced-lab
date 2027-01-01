#include <windows.h>
#include <string.h>

BOOL WINAPI DllMain(HINSTANCE hinst, DWORD reason, LPVOID reserved) {
    if (reason == DLL_PROCESS_ATTACH) {
        HANDLE f = CreateFileA("C:\\Users\\Public\\dll_executed.txt", GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
        if (f != INVALID_HANDLE_VALUE) {
            const char *msg = "DLL_PROCESS_ATTACH executed\r\n";
            DWORD written = 0;
            WriteFile(f, msg, (DWORD)strlen(msg), &written, NULL);
            CloseHandle(f);
        }
    }
    return TRUE;
}
