class Truvd < Formula
  desc "Run local test plans and review the evidence for each step"
  homepage "https://truvd.com/"
  version "0.7.15"

  on_macos do
    on_arm do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-mac-arm64.tar.gz"
      sha256 "58943ad91029196d122584684708b8402774a14b97f97dc61f9a88423285c641"
    end
    on_intel do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-mac-amd64.tar.gz"
      sha256 "5d4adebb4c3afe0880a90ccda433678ccbb13fa7997e406318b09f8704a43ee2"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-linux-arm64.tar.gz"
      sha256 "a10320570bc323f6cacbf57243655c8a665c146ddadc323977808dbbf083740a"
    end
    on_intel do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-linux-amd64.tar.gz"
      sha256 "e0cfde0a51154a149fc0401d1d6c8a53390de05e6d7fc0631717530aa72402e2"
    end
  end

  def install
    bin.install "truvd"
    prefix.install "LICENSE", "THIRD_PARTY_LICENSES.txt"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/truvd --version")
    system bin/"truvd", "project", "init", "--example"
    system bin/"truvd", "plan", "run", "first"
  end
end
