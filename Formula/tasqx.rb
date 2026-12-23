class Tasqx < Formula
  desc "Organiser for your AI: a backlog, a memory and a brief for your coding agent"
  homepage "https://github.com/dimitritholen/tasqx"
  # No `version`: Homebrew scans it out of the URL, and `brew audit` rejects
  # the field as redundant — the first check a tap maintainer runs, failing on
  # the formula this script exists to produce. Verified rather than assumed:
  # with the line gone, `brew info --json` still reports 0.19.0.
  #
  # Not an OSI-approved license, so homebrew-core is not a route this can ever
  # take. A tap is the whole distribution story, and that is a licensing
  # consequence rather than an omission.
  license "FSL-1.1-MIT"

  on_macos do
    on_arm do
      url "https://github.com/dimitritholen/tasqx/releases/download/v0.19.0/tasqx-v0.19.0-aarch64-apple-darwin.tar.gz"
      sha256 "0e5bd8abe429f808a069af6372f9bc43089ec90be0fab09a95364dbd3945ab88"
    end
    on_intel do
      url "https://github.com/dimitritholen/tasqx/releases/download/v0.19.0/tasqx-v0.19.0-x86_64-apple-darwin.tar.gz"
      sha256 "283cc07d28cf5c24d1ef9f6707d71f21deb41675b48a807c7b665aeb979d8e57"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/dimitritholen/tasqx/releases/download/v0.19.0/tasqx-v0.19.0-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "ee11c9b8a97e451e7281cb2b3460ddb9c50250341e5c6c65a931e45f1c80a735"
    end
  end

  def install
    bin.install "tasqx"
    # Connectors for `tasqx sync`: it shells out to `tasqx-remote-<name>` on
    # PATH, so leaving them out of `bin` would make `brew install tasqx` a
    # `tasqx sync setup` that can never find a remote.
    bin.install "tasqx-remote-dir"
    bin.install "tasqx-remote-r2"

    # Generated HERE, by the binary brew has just installed, and deliberately
    # NOT copied out of the archive's own `completions/` directory.
    #
    # The two are different artifacts. clap bakes `current_exe()` into the
    # registration script, so a copy made on a CI runner names a path that
    # exists on no other machine; the archive therefore ships the ACTIVATION
    # LINE, which invokes `tasqx` off $PATH and survives being moved. A package
    # manager can do better than a line for a human to paste, because it knows
    # the final path and owns a directory the shell already reads — which is the
    # whole reason this route exists: `brew install tasqx` and Tab works, with
    # nobody having read anything.
    #
    # The baked path is this version's Cellar path. An upgrade installs a new
    # version and runs this again, so the file and the binary move together.
    completions = buildpath/"generated-completions"
    completions.mkpath
    { "bash" => "tasqx", "zsh" => "_tasqx", "fish" => "tasqx.fish" }.each do |shell, name|
      (completions/name).write(
        with_env("TASQX_COMPLETE" => shell) { Utils.safe_popen_read(bin/"tasqx") },
      )
    end
    bash_completion.install completions/"tasqx"
    zsh_completion.install completions/"_tasqx"
    fish_completion.install completions/"tasqx.fish"
  end

  test do
    # A store of its own: the test must not find, or create, the tester's real
    # one. `ENV` takes strings, and a Pathname here is a TypeError at test time.
    ENV["TASQX_DB"] = (testpath/"tasks.db").to_s
    system bin/"tasqx", "init", "work"
    assert_match "Buy milk", shell_output("#{bin}/tasqx add Buy milk")

    # The completion files are the reason this formula exists, so the test
    # asserts they were generated rather than merely installed empty — and that
    # the path inside them is the one brew installed, which is the single thing
    # that cannot be checked before install time.
    registration = (share/"zsh/site-functions/_tasqx").read
    installed = (bin/"tasqx").to_s
    assert_match "#compdef tasqx", registration
    assert_match installed, registration
  end
end
