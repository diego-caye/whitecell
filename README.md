# WhiteCell

White blood cells patrol the body, spot what is wrong and raise the alarm. WhiteCell, written in [Blood](https://github.com/anomalyco/blood), does that with the files on your Windows PC. It looks for two kinds of trouble:

- **Forgotten keys**: AI, GitHub, Google, Amazon, Stripe or Mercado Pago keys, database passwords and private keys left in files.
- **Risky code** in your projects: checks turned off, data open to everyone, or text from a visitor that ends up running as an order.

It tells you where each one is, which to cure first and how. It only reads: you make the changes.

![A finished check-up: a test tube with the findings in layers and the list next to it](docs/window.png)

The check-up runs on your computer and your keys never leave it. If you want, an AI helps you tell real problems from harmless ones without ever seeing a key: Claude from the window, or any assistant that speaks MCP.

This is an early version, and there is no ready-made download: [build it](#build-it) from the source.

## Check your files

1. Open WhiteCell and press **Choose a folder**, or **Add my whole user folder**. You can also drag a project's folder onto the program's icon.
2. Press **Start check-up**. The tube fills while your files are read, and then settles in layers with the most urgent at the bottom. Press a layer to see only what is in it.
3. Press a finding to see every place where it is, how to cure it and a button that opens the page to change the key or read about the risk.

The same key in several files counts once, and so does the same kind of risk. A key is never shown whole: you see how it begins and its last four characters, enough to recognise it on the service's page. Passwords are not shown at all.

| Group | Meaning | What to do |
| --- | --- | --- |
| Sent with git | The key is in a file that git sends to a server, such as GitHub | Change it now. Deleting it from the file is not enough: it stays in the project's history. A password in a settings file that git sends counts too |
| Left behind | The key is where nobody expects it: editor history, AI chats, console history, downloads, logs | Change it and delete the copy |
| Weak spot | A line of your code has a known risk | Read how to cure it and change the line |
| To check | A value next to a name such as `password`, a session that has not expired, a Google key inside a web page, or code that is only a risk in some cases | See whether it is real |
| In its place | The key is in a `.env` or a `secrets` folder that git does not send, or where its own program keeps it | Nothing, if only you use the computer |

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
- It skips Windows, installed programs, downloaded libraries (`node_modules`, `site-packages`), caches and the data of your browsers. To look for keys inside one of those folders, choose it yourself.
- It does not look for risky code in tests, examples, packed files or built copies (`dist`, `build`). In queries put together with text it only counts values, not names of tables or columns.
- It does not download OneDrive files that are only in the cloud: it tells you how many there are.
- It does not look inside ZIP, PDF, Word or Excel files, or in old versions kept by git. Of a file larger than 256 MB it only reads the beginning.
- It cannot recognise a password alone in a note, with nothing next to it that names it.

### How long it takes

@@TIME@@

It reads first the files made to hold keys, then the ones people write, and data last, so what matters shows up early. Most of the time goes into opening files, which depends on the disk and on the antivirus: the second time is much faster.

## Ask Claude

This is optional and starts unconfigured. **Ask Claude** sends up to 60 findings at a time: what each one is, where it is and the line around it, with `[KEY]` in the place of any key. Claude says which look real, which are harmless and where to start.

There are two ways to do it, in the **Claude** screen, where you also choose the model and can try that it works.

| | API key | Claude Code |
| --- | --- | --- |
| What you need | A key from the [Claude Console](https://platform.claude.com/settings/keys) | [Claude Code](https://code.claude.com/docs/en/setup) installed and a Claude plan that includes it |
| What it costs | Usually a few cents per question, billed to your key | Nothing extra: it counts towards your plan's usage limit |
| What happens to your data | Anthropic keeps it for 30 days and does not train on it | Whatever the privacy settings of your Claude account say |

- **What is sent.** You see the whole text before accepting, and can delete anything from it. WhiteCell also takes out your user name and e-mail addresses, but it may miss something, so read it.
- **How far to trust it.** Claude can be wrong. It only sees the lines found, not your whole project. Its answer is shown next to each finding, but never moves one to another group or takes it off the list.
- **What is left of your plan.** With Claude Code, the screen shows how much of your 5-hour and weekly limits is used, after a test or a question. Claude Code gives that number, and it may stop doing so.

### With Claude Code

WhiteCell opens the Claude Code you installed, checks that it carries Anthropic's digital signature and asks the question with no tools and no access to your files. Claude Code can identify itself in two ways:

- **Sign-in.** Press **Sign in** in WhiteCell, or run `claude auth login`, and use your Claude account.
- **Token.** Run `claude setup-token` and copy the token it prints. In Windows, open *Edit environment variables for your account*, create `CLAUDE_CODE_OAUTH_TOKEN` with that value and open WhiteCell again. The token lasts a year, and any program you run can read that variable, so prefer the sign-in if it works for you.

WhiteCell never asks for your account or your token, and does not read or store them: Anthropic does not allow other programs to do that. Do not paste the token in the API key box; it is refused.

### How the API key is kept

It is encrypted in `%LOCALAPPDATA%\WhiteCell` twice: with a password you choose, which is not stored anywhere, and with Windows encryption, which only your user on that computer can open. A virus that copies the file cannot read the key without your password.

No encryption prevents this: a virus already running while you type the password can see what you type or change WhiteCell itself. Create a key only for WhiteCell, give it a low spending limit and delete it in the Console if you suspect anything.

## For other AIs and the console

`whitecell.exe` does the same check-ups without a window. Whatever it does shows up live in the window, with the name of who asked for it, and the window's own check-ups can be read from it. No answer ever has a whole key.

### MCP

An assistant can check a project, explain a finding and write down what it thinks of each one, which you then see in the window. In Claude Code:

```powershell
claude mcp add whitecell -- C:\path\to\whitecell.exe mcp
```

The **Connect another AI** screen of the window has this command with your own path, and the settings for other assistants. The tools are `check_files`, `list_findings`, `explain_finding` and `judge_finding`. None of them changes your files.

### Commands

```powershell
whitecell check C:\Projects          # looks for keys and risky code
whitecell show                       # the last check-up again
whitecell show 3                     # everything about finding 3
whitecell note 3 example no_rush "It is the key of the manual"
```

Add `--json` for programs and `--as NAME` to say who is asking. `check` answers 0 if there is nothing to cure, 1 if there is and 2 if it could not be done, so it also works as a step before publishing.

The last 12 check-ups are kept in `%LOCALAPPDATA%\WhiteCell\checks`, with the keys masked.

## Build it

You need [Blood](https://github.com/anomalyco/blood) 0.0.28, which uses LLVM to compile. It runs on 64-bit Windows.

```powershell
blood build whitecell_window.main -o WhiteCell.exe   # the window
blood build whitecell.main -o bin\whitecell.exe      # the commands and the MCP server
```

Keep the `scripts` and `bin` folders next to `WhiteCell.exe`. To use it on another computer, also put the 64-bit `vcruntime140.dll` from the Visual C++ Redistributable next to each program; without it, they do not start on a freshly installed Windows.

Before sending a change:

```powershell
blood check
blood lint
blood test
powershell -NoProfile -ExecutionPolicy Bypass -File tests\claude_tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tests\commands_tests.ps1
```

| Folder | Contents |
| --- | --- |
| `engine` | The shapes of the keys, the risks in code and how urgent each one is. Never touches the disk |
| `host` | Reads files and git settings, in a separate process |
| `record` | What a check-up found: groups, saved check-ups and the text for an AI |
| `cli` | The commands and the MCP server |
| `window` | The window |
| `scripts` | `claude.ps1` keeps the API key and talks to Claude; `pick.ps1` shows the folder dialog |
| `tests` | Tests of `claude.ps1` and of the commands. Those of the Blood code are next to it, in `*_tests.blood` |
