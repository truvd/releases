class Truvd < Formula
  desc "Run local test plans and review the evidence for each step"
  homepage "https://truvd.com/"
  version "0.7.14"

  on_macos do
    on_arm do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-mac-arm64.tar.gz"
      sha256 "9109fd134ed1b344925a48539604e0996882c4c5d74824c8b80d78b94f479e54"
    end
    on_intel do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-mac-amd64.tar.gz"
      sha256 "188f45df2cd1c0dc0fc5eb335c567befd3dd6ca0beeae85ec1b14eb677eb4725"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-linux-arm64.tar.gz"
      sha256 "dd173016b1707a727487aaad5103a6d2452f1ea56b423189232c855a54907e3e"
    end
    on_intel do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-linux-amd64.tar.gz"
      sha256 "d7d1221ef92ea80c2d9077dfbc6b3d0c354d732225ce26df99b9a4ca534f85bf"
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
