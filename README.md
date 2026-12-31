# WhiteCell

White blood cells patrol the body, spot what is wrong and raise the alarm. WhiteCell, written in [Blood](https://github.com/anomalyco/blood), does that with the files on your Windows PC. It looks for two kinds of trouble:

- **Forgotten keys**: AI, GitHub, Google, Amazon, Stripe or Mercado Pago keys, database passwords and private keys left in files.
- **Risky code** in your projects: checks turned off, data open to everyone, or text from a visitor that ends up running as an order.

It tells you where each one is, which to cure first and how. It only reads: you make the changes.

The check-up runs on your computer and your keys never leave it. If you want, Claude helps you tell real problems from harmless ones without ever seeing a key.

This is an early version. The search and the Claude script have automated tests, but the windows of this version have not been tried by hand yet. There is no ready-made download: [build it](#build-it) from the source.

## Check your files

1. Open WhiteCell. Your user folder is already chosen; add others if you keep projects elsewhere. You can also drag a project's folder onto the program's icon to check only that one.
2. Press **Start check-up**.
3. Press a finding to see every place where it is, how to cure it and a button that opens the page to change the key or read about the risk.

The same key in several files counts once, and so does the same kind of risk. A key is never shown whole: you see how it begins and its last four characters, enough to recognise it on the service's page. Passwords are not shown at all.

| Group | Meaning | What to do |
| --- | --- | --- |
| Sent with git | The key is in a file that git sends to a server, such as GitHub | Change it now. Deleting it from the file is not enough: it stays in the project's history |
| Left behind | The key is where nobody expects it: editor history, AI chats, console history, downloads, logs | Change it and delete the copy |
| Weak spot | A line of your code has a known risk | Read how to cure it and change the line |
| To check | A value next to a name such as `password`, a session that has not expired, or code that is only a risk in some cases | See whether it is real |
| In its place | The key is in a `.env` that git does not send, or where its own program keeps it | Nothing, if only you use the computer |

### Risks it knows

| Weak spots | To check |
| --- | --- |
| Certificate checks turned off | Text shown as HTML |
| Firebase or Supabase data open to everyone | Debug mode on |
| Running what a visitor sends | Server open to any website |
| System commands or database queries put together with text | Scripts that run what they download |
| Data formats that can run code | Too many permissions |
| Passwords with MD5 or SHA-1 | |
| Session signatures not checked | |

They are found line by line, mostly in Python, JavaScript, TypeScript and PHP, and in some settings, SQL and console files. WhiteCell does not follow a value from one line to another, so it misses problems that a full code review would find, and some lines it marks are harmless. **Finding nothing does not mean that a project is safe.** It is not an antivirus either: keep Windows Defender on.

### What it reads and what it does not

- It reads text files, including the UTF-16 ones PowerShell writes, and the databases of editors such as VS Code.
- It drops the usual examples from manuals, expired sessions and keys made to be public.
- It skips Windows, installed programs, downloaded libraries (`node_modules`, `site-packages`) and caches. To look for keys inside one of those folders, choose it yourself.
- It does not look for risky code in tests, examples, packed files or built copies (`dist`, `build`).
- It does not download OneDrive files that are only in the cloud: it tells you how many there are.
- It does not look inside ZIP, PDF, Word or Excel files, or in old versions kept by git. Of a file larger than 256 MB it only reads the beginning.
- It cannot recognise a password alone in a note, with nothing next to it that names it.

### How long it takes

An earlier build, which only looked for keys, took 38 seconds to read 45,693 files of installed programs (1.3 GB) on a PC with 16 threads. Most of that is opening the files, which depends on the disk and the antivirus the first time: repeating the search in a folder of 7,773 files went from 2.5 seconds to 0.5. This version has not been measured yet.

Those 45,693 files gave 20 false alarms about keys: 17 test certificates that come with Python and 3 fixed values set by their makers.

## Ask Claude

This is optional and starts unconfigured. **Ask Claude** sends up to 60 findings at a time: what each one is, where it is and the line around it, with `[KEY]` in the place of any key. Claude says which look real, which are harmless and where to start.

There are two ways to do it. You choose one the first time and can change it later.

| | API key | Claude Code |
| --- | --- | --- |
| What you need | A key from the [Claude Console](https://platform.claude.com/settings/keys) | [Claude Code](https://code.claude.com/docs/en/setup) installed and a Claude plan that includes it |
| What it costs | Usually a few cents per question, billed to your key | Nothing extra: it counts towards your plan's usage limit |
| What happens to your data | Anthropic keeps it for 30 days and does not train on it | Whatever the privacy settings of your Claude account say |

- **What is sent.** You see the whole text before accepting, and can delete anything from it. WhiteCell also takes out your user name and e-mail addresses, but it may miss something, so read it.
- **How far to trust it.** Claude can be wrong. It only sees the lines found, not your whole project. Its answer is shown next to each finding, but never moves one to another group or takes it off the list.

### With Claude Code

WhiteCell opens the Claude Code you installed, checks that it carries Anthropic's digital signature and asks the question with no tools and no access to your files. Claude Code can identify itself in two ways:

- **Sign-in.** Press **Sign in** in WhiteCell, or run `claude auth login`, and use your Claude account.
- **Token.** Run `claude setup-token` and copy the token it prints. In Windows, open *Edit environment variables for your account*, create `CLAUDE_CODE_OAUTH_TOKEN` with that value and open WhiteCell again. The token lasts a year, and any program you run can read that variable, so prefer the sign-in if it works for you.

WhiteCell never asks for your account or your token, and does not read or store them: Anthropic does not allow other programs to do that. Do not paste the token in the API key box; it is refused.

### How the API key is kept

It is encrypted in `%LOCALAPPDATA%\WhiteCell` twice: with a password you choose, which is not stored anywhere, and with Windows encryption, which only your user on that computer can open. A virus that copies the file cannot read the key without your password.

No encryption prevents this: a virus already running while you type the password can see what you type or change WhiteCell itself. Create a key only for WhiteCell, give it a low spending limit and delete it in the Console if you suspect anything.

## From the console

```powershell
.\WhiteCell.exe --scan C:\Projects | Out-Host
```

It prints the same list, with the keys masked. The exit code is 1 if something was found, 0 if not and 2 if the check-up failed. `| Out-Host` makes PowerShell wait for it to finish.

An assistant such as Claude Code can use this to go through many files without reading them or seeing your keys. Ask it something like: "Run `WhiteCell.exe --scan .` and tell me what to fix first".

## Build it

You need [Blood](https://github.com/anomalyco/blood) 0.0.28, which uses LLVM to compile. It runs on 64-bit Windows.

```powershell
blood build -o WhiteCell.exe
```

Keep the `scripts` folder next to `WhiteCell.exe`. To use it on another computer, also put the 64-bit `vcruntime140.dll` from the Visual C++ Redistributable next to it; without it, the program does not start on a freshly installed Windows.

Before sending a change:

```powershell
blood check
blood lint
blood test
powershell -NoProfile -ExecutionPolicy Bypass -File tests\claude_tests.ps1
```

| Folder | Contents |
| --- | --- |
| `engine` | The shapes of the keys, the risks in code and how urgent each one is. Never touches the disk |
| `host` | Reads files and git settings, in a separate process |
| `app` | The window |
| `scripts` | `claude.ps1` keeps the API key and talks to Claude; `pick.ps1` shows the folder dialog |
| `tests` | Tests of `claude.ps1`. Those of the Blood code are next to it, in `*_tests.blood` |
