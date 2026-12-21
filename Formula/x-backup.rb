# typed: false
# frozen_string_literal: true

class XBackup < Formula
  desc "MongoDB/PostgreSQL backup & restore CLI - full/incremental, PITR, encrypted, S3-compatible"
  homepage "https://github.com/x-mesh/x-backup"
  version "0.9.0"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/x-mesh/x-backup/releases/download/v0.9.0/x-backup_darwin_arm64.tar.gz"
      sha256 "31293e176f1c32dac0b45886248e0603e3819d329b5b754ff83dd2ed30528439"
    end
    if Hardware::CPU.intel?
      url "https://github.com/x-mesh/x-backup/releases/download/v0.9.0/x-backup_darwin_amd64.tar.gz"
      sha256 "44dbe6a4c7f67b260c9e3d039071d5b325a29be72b437780ec6352d6337df382"
    end
  end

  on_linux do
    if Hardware::CPU.intel? && Hardware::CPU.is_64_bit?
      url "https://github.com/x-mesh/x-backup/releases/download/v0.9.0/x-backup_linux_amd64.tar.gz"
      sha256 "1690629376bf129046f0533dc8c001004756e0f0b5cfa7abe71c6e33e6c44bb1"
    end
    if Hardware::CPU.arm? && Hardware::CPU.is_64_bit?
      url "https://github.com/x-mesh/x-backup/releases/download/v0.9.0/x-backup_linux_arm64.tar.gz"
      sha256 "422e585677649efa0ff5dabb766af5aa35eb7430b7a77d9d5a4f75cfac4fd861"
    end
  end

  def install
    bin.install "x-backup"
  end

  def caveats
    <<~EOS
      백업/복구는 네이티브 드라이버로 동작합니다 — mongodump/mongorestore·pg_dump 등
      외부 CLI 도구는 필요하지 않습니다.

      자기 갱신: x-backup update  (brew 설치는 brew upgrade로 위임됩니다)
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/x-backup --version")
  end
end
