pkgs: with pkgs; [
  ( maven.override
      { jdk_headless = openjdk21_headless;
      }
  )
  jdt-language-server
  openjdk21_headless
  vscode-extensions.vscjava.vscode-java-debug
  vscode-extensions.vscjava.vscode-java-test
]
