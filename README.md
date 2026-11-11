# dotfiles

my dotfiles

## 管理方針

| 対象 | 管理方法 |
| --- | --- |
| ホームディレクトリの設定ファイル | chezmoi (`home/`) |
| OS のパッケージ | Arch Linux は pacman、それ以外は pacapt |
| プロジェクトごとの Python／Conda 環境 | pixi |
| Zsh プラグイン | Zinit |

Arch Linux では [Hyprland](https://hypr.land/) と必要なアプリを pacman から導入します。日本語入力には Fcitx5 と Karukan を使い、`karukan-git` と `ttf-udev-gothic` は AUR から makepkg で導入します。Debian 系では pacapt が apt を呼び出し、UDEV Gothic は chezmoi が公式リリースから取得します。OS ごとのパッケージ名は `packages/<ID>/packages.txt` に置き、個別一覧がない Debian 系ディストリビューションでは Debian の一覧を使います。

## 初回セットアップ

Linux では以下を実行します。スクリプトが OS のパッケージマネージャーでツールを導入し、必要なら pixi と chezmoi を公式インストーラーから導入して、chezmoi の設定を適用します。Arch Linux では pacman、それ以外では pacapt を使います。実行には zsh が必要です。
Zinit が未導入の場合はユーザー領域に取得し、Zsh の初回起動時にプラグインを読み込みます。

```zsh
zsh scripts/bootstrap.zsh
```

## KVM/QEMU での確認

Arch Linux と Debian の cloud image を使い、bootstrap と設定配置を確認できます。Arch VM は GTK ウィンドウで起動して Hyprland/Waybar を表示し、Waybar の起動確認後に画面を保存します。Debian は headless で bootstrap を確認します。QEMU、KVM、GTK 表示、`cloud-localds`、`socat` が使える Linux ホストで実行します。

```zsh
zsh scripts/bootstrap.zsh
bash tests/qemu.sh
```

QEMU、KVM、cloud image 用ツールは OS 別パッケージ一覧に含めています。Arch は画面を開いて Waybar の起動を確認し、Debian は headless で設定配置を確認します。VM の仮想ディスクは一時領域に作り、テスト終了時に削除します。cloud image と画面キャプチャだけを `~/.cache/dotfiles-kvm/` に保存します。初回はパッケージ導入と Karukan のビルドに時間がかかります。`--clean` は cloud image を再取得するときに使います。必要なら `QEMU_MEMORY` と `QEMU_CPUS` で VM のメモリと CPU 数を変更できます。

設定を手動で適用する場合は、chezmoi のソースとしてこのリポジトリを指定します。

```bash
chezmoi --source "$PWD" apply
```

`.chezmoiroot` が `home/` を chezmoi のソース状態として選び、リポジトリ内のスクリプトやドキュメントをホームへ配置しません。

Windows VM は QEMU/KVM、OVMF、swtpm を使って起動します。ISO を引数に指定してください。仮想ディスクと TPM 状態は `~/.local/share/windows-vm/` に作成し、画面は 1920 × 1080 で起動します。ホストに MSDM テーブルがあり、そのコピーが `~/.cache/dotfiles-kvm/msdm.bin` にある場合は VM に渡します。

```bash
bash scripts/windows-vm.sh /path/to/Windows.iso
```

## 構成

```text
home/                   chezmoi 管理対象
  dot_agents/skills/    Codex 用スキル（~/.agents/skills/）
  dot_config/alacritty/ Alacritty 設定
  dot_config/udev/      udev rule
  run_after_udev-rules.sh システム側 rule の同期
packages/               OS／パッケージマネージャー別の package list
  arch/packages.txt     Arch Linux の CLI、Hyprland／Wayland パッケージ
  debian/packages.txt   Debian 系の CLI パッケージ
scripts/bootstrap.zsh   Linux bootstrap
tests/                  KVM/QEMU での確認
```

Hyprland は `~/.config/hypr/hyprland.lua` で設定します。起動時に Waybar、Mako、壁紙、NetworkManager と Bluetooth のトレイアプレット、hypridle を起動します。hypridle は5分で画面をロックし、10分で画面を消灯します。Waybar にネットワーク、音量、明るさ、バッテリーをまとめています。ネットワーク項目をクリックすると接続設定、音量項目をクリックすると音声設定が開き、音量項目の中クリックでミュート、スクロールで音量を調整します。明るさは項目のスクロールかキーボードの Fn キーで調整できます。画面配置は Super+Shift+D から開けます。アプリ一覧から GTK 外観設定を起動できます。NetworkManager は `systemd-networkd` が動作中なら自動起動しません。ネットワークを二重管理しないためです。その場合は既存の接続方式を確認してから、必要に応じて `sudo systemctl enable --now NetworkManager.service` を実行してください。Thunderbolt 機器の認証には `boltctl` を使えます。Bolt は対応機器の接続時に起動します。

端末は Kitty、アプリ一覧は Rofi、ファイラーは Thunar、PDF・EPUB ビューアーは Zathura です。Thunar は GVfs でゴミ箱を使え、Tumbler がサムネイルを表示し、Xarchiver と Thunar のアーカイブプラグインで圧縮・展開できます。Super+Q で端末、Super+R でアプリ一覧、Super+C または Alt+F4 でアクティブなウィンドウを閉じます。Arch には Firefox と Code、Debian 系には Firefox ESR と Visual Studio Code を導入します。Code にはホストのフォントや文字サイズ、Firefox にはブックマークバーやダウンロード確認などの設定を反映します。Kitty は UDEV Gothic を使い、Debian 系では chezmoi が Nerd Fonts 合成前のフォントを配置します。

Arch では greetd と ReGreet のグラフィカルなログイン画面を使い、ログイン後に Hyprland を起動します。chezmoi は設定を `/etc/greetd/` に配置し、別のログインマネージャが有効でない場合に greetd を有効化します。既存のログインマネージャは置き換えません。Debian 系では現在の構成に Hyprland がないため greetd は導入しません。Waybar、Rofi、通知、ログイン画面は共通の色とアイコンで揃え、Hyprland のウィンドウ影は無効にしています。

Zellij は対話シェルで自動起動しますが、Arch Linux では自動起動しません。

udev rule は `~/.config/udev/rules.d/` で管理します。chezmoi apply 時にシステム側と内容が異なる場合だけ `/etc/udev/rules.d/` へ反映し、ルールを再読み込みします。その場合は sudo が必要です。

Neovim plugin の更新は Neovim 内の `:lua vim.pack.update(nil, { force = true })` で実行します。
