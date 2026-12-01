cask "ghostty-qtfocus" do
  version "1.4.0-qtfocus.4"
  sha256 "1f620bf1e6d5a149782ba7e2100303831fb95ecc8584bfc32e7dbae475ab753f"

  url "https://github.com/vcekron/ghostty/releases/download/v#{version}/Ghostty.zip"
  name "Ghostty (quick terminal focus fix, grid splits)"
  desc "Terminal emulator that uses platform-native UI and GPU acceleration"
  homepage "https://github.com/vcekron/ghostty"

  livecheck do
    url :url
    regex(/^v?(\d+(?:\.\d+)+-qtfocus\.\d+)$/i)
    strategy :github_latest
  end

  conflicts_with cask: [
    "ghostty",
    "ghostty@tip",
  ]
  depends_on macos: :ventura

  app "Ghostty.app"
  manpage "#{appdir}/Ghostty.app/Contents/Resources/man/man1/ghostty.1"
  manpage "#{appdir}/Ghostty.app/Contents/Resources/man/man5/ghostty.5"
  bash_completion "#{appdir}/Ghostty.app/Contents/Resources/bash-completion/completions/ghostty.bash"
  zsh_completion "#{appdir}/Ghostty.app/Contents/Resources/zsh/site-functions/_ghostty"
  fish_completion "#{appdir}/Ghostty.app/Contents/Resources/fish/vendor_completions.d/ghostty.fish"

  postflight_steps do
    run "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "{{appdir}}/Ghostty.app"], must_succeed: false
  end

  uninstall quit: "com.mitchellh.ghostty"

  zap trash: [
    "~/.cache/ghostty",
    "~/.config/ghostty",
    "~/Library/Application Support/com.mitchellh.ghostty",
    "~/Library/Caches/com.mitchellh.ghostty",
    "~/Library/HTTPStorages/com.mitchellh.ghostty",
    "~/Library/Preferences/com.mitchellh.ghostty.plist",
    "~/Library/Saved Application State/com.mitchellh.ghostty.savedState",
    "~/Library/WebKit/com.mitchellh.ghostty",
  ]
end
