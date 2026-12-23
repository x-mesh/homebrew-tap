cask "term-mesh@preview" do
  version "0.316.0-preview.31"
  sha256 "3a66b90eb9e961f2d9109d72d8bd9d258a95db825629aa177bc0e1d8f6c039bc"

  url "https://github.com/x-mesh/term-mesh/releases/download/v#{version}/term-mesh-macos-#{version}.dmg"
  name "term-mesh"
  desc "Terminal emulator with tabs, splits, and agent orchestration"
  homepage "https://github.com/x-mesh/term-mesh"

  conflicts_with cask: "x-mesh/tap/term-mesh"
  depends_on macos: :ventura

  app "term-mesh.app"
  binary "#{appdir}/term-mesh.app/Contents/Resources/bin/tm-agent"
  binary "#{appdir}/term-mesh.app/Contents/Resources/bin/term-mesh-run"

  # Fresh installs never run the uninstall stanza below, so a hand-installed
  # copy could still be holding the bundle when brew moves the new one in.
  # pkill matches on process name only, so unlike AppleScript it can never
  # put up a GUI prompt — see the uninstall comment for why that matters.
  #
  # Leave term-meshd running. It owns the PTYs of daemon panes, so killing it
  # ends every shell and agent in them. The relaunched app finds the older
  # daemon and replaces it in place with the bundled binary
  # (`daemon.replace`, docs/daemon-live-replace.md), which keeps the shells.
  # A daemon too old for that keeps running until its shells end.
  #
  # Scope it to the bundle this install actually replaces. Matching on process
  # name alone means an unguarded preflight kills every running term-mesh on
  # the machine, including one launched from outside appdir that this install
  # never touches. That is what lets an isolated `--appdir` install — the
  # release smoke test — run beside a live app instead of taking it down.
  preflight do
    if File.exist?("#{appdir}/term-mesh.app")
      quit = system_command "/usr/bin/pkill",
                            args:         ["-x", "term-mesh"],
                            must_succeed: false
      sleep 2 if quit.success?
    end
  end

  # Relaunch the app when the uninstall stanza below quit it for this upgrade,
  # as the in-app update does. Its early_script leaves the marker only when
  # the app was running, and the app keeps its Projects for the relaunch when
  # it finds the marker at quit (BrewSelfUpdater.caskUpgradeMarkerPath). Older
  # markers were left by `brew uninstall` or a failed upgrade.
  postflight do
    system_command "/usr/bin/xattr",
                   args: ["-dr", "com.apple.quarantine", "#{appdir}/term-mesh.app"],
                   sudo: false
    marker = File.expand_path("~/Library/Caches/term-mesh/brew-cask-upgrade")
    if File.exist?(marker)
      fresh = Time.now - File.mtime(marker) < 600
      File.delete(marker)
      if fresh
        system_command "/usr/bin/open",
                       args:         ["#{appdir}/term-mesh.app"],
                       must_succeed: false
      end
    end
  end

  # Quit a running term-mesh before brew replaces the bundle. macOS
  # technically allows replacing a running .app via rename, but brew-cask
  # sometimes silently no-ops the move when the app holds an active
  # LaunchServices registration — leaving the user on the old version with a
  # "successfully installed" message.
  #
  # This belongs in `uninstall quit:`, which brew runs on upgrade while the
  # old bundle is still in place, so the bundle id resolves and the app exits
  # gracefully before the move.
  #
  # Do NOT do this from `preflight` with a name-based AppleScript
  # (`tell application "term-mesh" to quit`): on upgrade, preflight runs
  # *after* brew has already removed /Applications/term-mesh.app, macOS cannot
  # resolve the name, and it puts up a blocking "choose application" chooser.
  # The upgrade then hangs until a human dismisses it — `must_succeed: false`
  # does not help, because the call never returns at all.
  #
  # brew runs this stanza from the cask that is already installed, so a
  # daemon kill here outlives its removal by one upgrade. Do not add one back:
  # see the preflight comment. For the same reason the relaunch marker below
  # starts working one upgrade after the release that adds it.
  #
  # early_script runs before quit. It marks that brew is quitting a running
  # app, so the app saves for a relaunch and the postflight above relaunches
  # it. `brew uninstall` writes the marker too; nothing relaunches then.
  uninstall early_script: {
              executable:   "/bin/sh",
              args:         ["-c", 'if /usr/bin/pgrep -xq term-mesh; then /bin/mkdir -p "$HOME/Library/Caches/term-mesh" && /usr/bin/touch "$HOME/Library/Caches/term-mesh/brew-cask-upgrade"; fi; exit 0'],
              must_succeed: false,
            },
            quit:         "com.termmesh.app"

  zap trash: [
    "~/.term-mesh",
    "~/Library/Application Support/term-mesh",
    "~/Library/Caches/com.termmesh.app",
    "~/Library/Preferences/com.termmesh.app.plist",
    "~/Library/Saved Application State/com.termmesh.app.savedState",
  ]

  caveats <<~CAVEATS
    term-mesh is distributed without Apple notarization.
    This cask automatically removes the quarantine attribute so the app
    launches without a Gatekeeper warning. If you prefer to verify the
    Gatekeeper flow manually, run the following after install:

      xattr -dr com.apple.quarantine #{appdir}/term-mesh.app

    The bundled CLI helpers (tm-agent, term-mesh-run) are symlinked to
    #{HOMEBREW_PREFIX}/bin.
  CAVEATS
end
