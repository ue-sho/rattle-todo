# Windows 11 と WSL2 での構築

## 実測環境（2026-12-20）

| 項目 | 確認結果 |
| --- | --- |
| Windows | 11 Pro 26H2、ビルド 26300.10251、64 ビット |
| CPU | AMD Ryzen 5 5600、6 コア 12 スレッド、AVX2 対応 |
| 物理メモリ | 搭載 32 GiB、調査開始時の空き約 10.7 GiB |
| C ドライブ | 1 TB NVMe SSD、開始時の空き約 305.5 GiB |
| WSL | 2.3.26.0、Ubuntu（WSL2）、24.04.1 LTS、Linux 5.15.167.4 |
| Ubuntu | x86_64、12 論理 CPU、メモリ約 15.6 GiB、初期空き約 14.8 GiB、Swap 4 GiB |
| 作業先 | ext4 の ~/develop、初期の論理空き約 880 GiB。上限はホスト SSD の空きにも依存 |
| ツール | Git 2.56.0、tmux 3.4、Rust 1.99.0-nightly、Bazelisk v1.27.0、Bazel 9.3.1 |
| Docker CLI | Windows 28.1.1、Ubuntu 27.5.1。今回の構築は Ubuntu で直接実行 |

WSL2 と Ubuntu は導入済みだった。既存の開発ディレクトリに合わせ、公式とアプリを同じ階層に置いた。Windows からはエクスプローラーで `\\wsl.localhost\Ubuntu\home` を開き、Linux ユーザーの `develop` に進む。Windows 上のコピーでビルドしない。

## 初回

PowerShell で現在のディストリビューション名と世代を調べる。

```powershell
wsl.exe --version
wsl.exe --list --verbose
wsl.exe -d Ubuntu --cd '~'
```

Ubuntu がない場合は管理者 PowerShell で `wsl.exe --install -d Ubuntu-24.04` を実行し、再起動が求められた場合のみ再起動する。初回の Linux ユーザー登録を終え、以後は一覧に表示された名前を指定する。

Ubuntu で次を実行する。Git がなければ先に `sudo apt-get update && sudo apt-get install git` を使う。

```bash
mkdir -p ~/develop
cd ~/develop
git clone -b feature/verified-rattle-todo https://github.com/ue-sho/rattle-todo.git
cd rattle-todo
scripts/setup-wsl.sh
export PATH="$HOME/.cargo/bin:$PATH"
tmux new-session -d -s rattle-bootstrap -c "$PWD" 'JOBS=3 CARGO_BUILD_JOBS=5 taskset -c 0-7 make bootstrap'
tail -f logs/bootstrap.log
```

この並列数と CPU 番号は今回の PC 用。指定なしの `make bootstrap` は Stage 1 のバッチを 2 並列、Cargo を 4 並列にする。公式の目安は 12 コア・32 GiB。Stage 1 の 1 ジョブは最大約 4 GiB で、後半では `nproc` も使われる。メモリ圧迫時は再開時に JOBS を下げる。ホストの空きに注意し、既存の .wslconfig や Docker 環境を変更する必要があるかは個別に判断する。今回 .wslconfig はなく、新規作成も WSL のシャットダウンも行っていない。

## 自動スリープと監視

Windows の自動スリープは AC 120 分、DC 10 分。Windows Update のアクティブ時間は 13 時から翌 1 時。更新による再起動は保証できない。電源プランは変更しなかった。

ビルド用 tmux を起動した後、別の PowerShell から次を実行し、そのウィンドウを残す。対象の tmux が終了するまで WSL クライアントを維持し、Windows の自動スリープを抑止する。画面消灯、手動スリープ、再起動は妨げない。

```powershell
$homeLinux = (wsl.exe -d Ubuntu --exec printenv HOME).Trim().Replace('/', '\')
& "\\wsl.localhost\Ubuntu$homeLinux\develop\rattle-todo\scripts\Keep-RattleAwake.ps1"
```

`tail -f` は Ctrl+C で終了でき、tmux のビルドは継続する。状態の確認と再開は [開発手順](development.md) を参照。ホストの再起動後は tmux も止まるため、再開時には再度スリープ抑止を実行する。
