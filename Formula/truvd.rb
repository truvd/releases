class Truvd < Formula
  desc "Run local test plans and review the evidence for each step"
  homepage "https://truvd.com/"
  version "0.7.13"

  on_macos do
    on_arm do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-mac-arm64.tar.gz"
      sha256 "f72cf914245582319137a55f543f2ca2a0f8d1f5356636bd41e25c02a998af88"
    end
    on_intel do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-mac-amd64.tar.gz"
      sha256 "3afc7bd9cf692a07508904c341536bda3d046c50d7ccc2fee1c62771fd5b2427"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-linux-arm64.tar.gz"
      sha256 "c473a5df24faf518fbb2956e920cb69cc40fa25e5a5d3404238058a94390e320"
    end
    on_intel do
      url "https://github.com/truvd/releases/releases/download/v#{version}/truvd-linux-amd64.tar.gz"
      sha256 "bc63614ca20dbea4853fe85da8061be03ffd4e22ced00b79b3f3206fb098431d"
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
