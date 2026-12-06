pkgs: with pkgs; [
  ( maven.override
      { jdk_headless = openjdk21_headless;
      }
  )
  jdt-language-server
  openjdk21_headless
  vscode-extensions.vscjava.vscode-java-debug
  # Temporary: nixpkgs' java-test 0.45.0 requires ASM < 9.10, which conflicts with JDT LS's ASM 9.10.1.
  (vscode-utils.buildVscodeMarketplaceExtension {
    mktplcRef = {
      publisher = "vscjava";
      name = "vscode-java-test";
      version = "0.47.0";
      hash = "sha256-UL9sCPstd857xs8KTckpkLPR+UkA1GvjIhE9HFtAJ0s=";
    };
  })
]
