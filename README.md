<p align="center"><img src="docs/logo.svg" width="112" alt=""></p>
<h1 align="center">WhiteCell</h1>
<p align="center">A check-up for the files of your projects, written in <a href="https://github.com/anomalyco/blood">Blood</a>.</p>

White blood cells patrol the body, spot what is wrong and raise the alarm. WhiteCell does that with the files on your Windows PC. It looks for two kinds of trouble:

- **Forgotten keys**: AI, GitHub, Google, Amazon, Stripe or Mercado Pago keys, database passwords and private keys left in files.
- **Risky code** in your projects: checks turned off, data open to everyone, or text from a visitor that ends up running as an order.

It tells you where each one is, which to cure first and how. It only reads: you make the changes. Everything happens on your computer, and your keys never leave it.

| Before | After |
| --- | --- |
| ![Eight keys shared with git, three left behind and six weak spots, in the layers of a test tube](docs/before.png) | ![The same project once cured: every key is in its place, and 20 findings were cured](docs/after.png) |

The pictures are of an invented bakery with made-up keys. [Make it yourself](#try-it-on-a-sick-project) to see the same.

If you want, an AI helps you tell real problems from harmless ones without ever seeing a key: Claude from the window, with [your own subscription](#use-your-claude-subscription) or an API key, or [any assistant that speaks MCP](#for-other-ais-and-the-console).

**[Download WhiteCell](https://github.com/diego-caye/whitecell/releases/latest)** for 64-bit Windows, unzip it wherever you like and open `WhiteCell.exe`. There is nothing to install.

- This is an early version and it is not signed, so Windows may warn you the first time. If you would rather not trust the download, [build it](#build-it) from the source.
- If Windows says that `VCRUNTIME140.dll` is missing, install Microsoft's [Visual C++ Redistributable](https://aka.ms/vc14/vc_redist.x64.exe). Most PCs already have it.

## Does it work?

Measured with version 0.2.0 on 31 December 2026, on public projects so that you can repeat it.

| Exam | Result |
| --- | --- |
| [leaky-repo](https://github.com/Plazmaz/leaky-repo), a folder of leaked passwords that comes with its own answers | It tells **66 of the 96** secrets, in **32 of the 42** files that have any, and marks nothing in other files |
| Eight healthy projects: Django, Express, FastAPI, Flask, Laravel, Requests, Vite and Vercel's Commerce | **One urgent alarm in 16,979 files**: a development password, commented out, in Laravel's `docker-compose.yml` |
| Three web applications made vulnerable on purpose: [NodeGoat](https://github.com/OWASP/NodeGoat), [PyGoat](https://github.com/adeyosemanputra/pygoat) and [Vulnerable Flask App](https://github.com/we45/Vulnerable-Flask-App) | It finds visitors' text run as code, database queries put together with text, data formats that can run code and passwords with a weak hash |

What it misses in the first exam is mostly passwords that are ordinary words, the sign-ins Firefox saves and a few rare formats. In the healthy projects it also marks 45 lines as weak spots, in Laravel, Django and FastAPI, and 83 as things to check. Most of them are there on purpose: a framework does put queries together. Yours will have some of those too.

To repeat the first one:

```powershell
git clone https://github.com/Plazmaz/leaky-repo C:\leaky-repo
powershell -NoProfile -ExecutionPolicy Bypass -File tests\leaky_repo.ps1 C:\leaky-repo
```

**How long it takes.** On a PC with 16 threads and an NVMe disk, a user folder with 64,825 files (9.2 GB) took 58 seconds, and a folder with 95,000 files of projects, about 3 minutes. Most of that is Windows opening files and the antivirus looking at them, so the second time is faster. It reads first the files made to hold keys, then the ones people write, and data last: what matters shows up early.

## Check your files

The first time you open it, WhiteCell shows you around with an example: where to choose a folder, how to read the tube, how a finding is cured. It takes a minute, **Skip** or Esc leaves it, and **Show me how it works** brings it back.

![The tour at its fourth stop: a finding lit up with its steps, and a card that explains it](docs/tour.png)

1. Open WhiteCell and press **Choose a folder**, or **Add my whole user folder**. You can also drag a project's folder onto the program's icon.
2. Press **Start check-up**. The tube fills while your files are read, and then settles in layers with the most urgent at the bottom. Press a layer to see only what is in it.
3. Press a finding to see every place where it is and how to cure it, step by step.
4. When you have made the changes, press **Check again**. It tells you how many findings are cured.

![A Stripe key found in a file that git keeps, with the three steps to cure it](docs/steps.png)

The same key in several files counts once, and so does the same kind of risk. A key is never shown whole: you see how it begins and its last four characters, enough to recognise it on the service's page. Passwords are not shown at all.

| Group | Meaning | What to do |
| --- | --- | --- |
| Shared with git | The key is in a file that git sends to a server, such as GitHub | Change it now: it stays in the project's history even if you delete it from the file. If the project was never sent, taking the file out of git is enough |
| Left behind | The key is where nobody expects it: editor history, AI chats, console history, downloads, logs | Change it and delete the copy |
| Weak spot | A line of your code has a known risk | Read how to cure it and change the line |
| To check | A value next to a name such as `password`, a session that has not expired, a Google key inside a web page, or code that is only a risk in some cases | See whether it is real |
| In its place | The key is in a `.env` or a `secrets` folder that git does not send, or where its own program keeps it | Nothing, if only you use the computer |

### Try it on a sick project

This makes the bakery of the pictures, with everything wrong. Every key in it is made up on the spot and opens nothing.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tests\sample.ps1 C:\sample
.\WhiteCell.exe C:\sample
```

Run the first line again with `-Cured` at the end to follow the steps that WhiteCell gives, and then press **Check again**.

### What it reads and what it does not

- It reads text files, including the UTF-16 ones PowerShell writes, and the databases of editors such as VS Code.
- It drops the usual examples from manuals, expired sessions and keys made to be public.
- It skips Windows, installed programs, downloaded libraries (`node_modules`, `site-packages`), caches and the data of your browsers. To look for keys inside one of those folders, choose it yourself.
- It does not look for risky code in tests, examples, packed files or built copies (`dist`, `build`). In queries put together with text it only counts values, not names of tables or columns.
- It does not download OneDrive files that are only in the cloud: it tells you how many there are.
- It does not look inside ZIP, PDF, Word or Excel files, or in old versions kept by git. Of a file larger than 256 MB it only reads the beginning.
- It cannot recognise a password alone in a note, with nothing next to it that names it.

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

## Ask Claude

This is optional. **Ask Claude** sends up to 60 findings at a time: what each one is, where it is and the line around it, with `[KEY]` in the place of any key. Claude says which look real, which are harmless and where to start.

![The text that Claude will get, finding by finding, with a button to leave each one out](docs/ask.png)

- **What is sent.** You see it all before accepting, and can leave out any finding. WhiteCell takes out the keys, your user name and e-mail addresses, but file names, server addresses and the rest of each line stay, so read it.
- **How far to trust it.** Claude can be wrong. It only sees the lines found, not your whole project. Its answer is shown next to each finding, but never moves one to another group or takes it off the list. Once you cure a finding, what it said about it is gone.

![Claude's answer: a summary of where to start, and its opinion under each finding](docs/answered.png)

In a wide window the list stays on the left, and everything about the finding you press goes on the right:

![The same answer in a wide window: the list on the left, and on the right a GitHub key with Claude's opinion and the three steps to cure it](docs/wide.png)

There are two ways to do it, in the **Claude** screen, where you also choose the model and can try that it works.

| | Your Claude subscription | An API key |
| --- | --- | --- |
| What you need | [Claude Code](https://code.claude.com/docs/en/setup) installed and a Pro, Max, Ultra, Team or Enterprise plan | A key from the [Claude Console](https://platform.claude.com/settings/keys) |
| What it costs | Nothing extra: it counts towards your plan's limits | Usually a few cents per question, billed to your key |
| What happens to your data | Whatever the privacy settings of your Claude account say | Anthropic keeps it for 30 days and does not train on it |

### Use your Claude subscription

WhiteCell asks through Claude Code, Anthropic's own program, so you need it installed. In PowerShell:

```powershell
irm https://claude.ai/install.ps1 | iex
```

**The easy way** is to sign in: open the **Claude** screen, choose **My Claude plan** and press **Sign in**. Your browser opens, you accept, and that is all.

**With a token**, if you prefer not to leave Claude Code signed in on that computer. The **Claude** screen has these steps too, with buttons to copy what you need:

1. Run `claude setup-token` in a terminal. Your browser opens; accept there, and the token is printed in the terminal. It lasts a year.
2. Copy it right away: Claude Code does not save it anywhere.
3. Give it to WhiteCell through the variable `CLAUDE_CODE_OAUTH_TOKEN`, in one of these two ways:
   - **Only for this program.** Open WhiteCell from PowerShell like this and paste the token when it asks. It is forgotten when you close them:

     ```powershell
     $env:CLAUDE_CODE_OAUTH_TOKEN = Read-Host "Token"
     .\WhiteCell.exe
     ```

   - **For good.** Press **Open the Windows variables** in the **Claude** screen. In the upper list press *New*, and create `CLAUDE_CODE_OAUTH_TOKEN` with the token as its value. Then close WhiteCell and open it again. Any program you run can read it there.
4. In the **Claude** screen press **Test it**. It should say *Claude Code is installed and has a token*, and how much of your plan is used.

![The Claude screen: the plan is chosen, Claude Code has a token, and two bars show how much of the plan is used](docs/claude.png)

Treat the token as a password: whoever has it can spend your plan. Do not put it in a project's files; WhiteCell would raise the alarm. When it expires, make another one the same way.

WhiteCell never asks for your account or your token, and does not read or store them: Anthropic does not allow other programs to do that. It checks that Claude Code carries Anthropic's digital signature and asks the question with no tools and no access to your files. Claude Code also says how much of your 5-hour and weekly limits is used; it may stop doing so.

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

**On Linux** the commands and the MCP server work too, and keep the check-ups in `~/.local/share/whitecell/checks`. Tried on Debian 13 with seven of the projects above: the findings are the same ones as on Windows, line by line. The window is only for Windows.

## Build it

You need [Blood](https://github.com/anomalyco/blood) 0.0.28, which uses LLVM to compile. On 64-bit Windows:

```powershell
blood build whitecell_window.main -o WhiteCell.exe   # the window
blood build whitecell.main -o bin\whitecell.exe      # the commands and the MCP server
```

On Linux, with `clang` and `lld` installed, only the second: `blood build whitecell.main -o whitecell`.

Keep the `scripts` and `bin` folders next to `WhiteCell.exe`. On another computer they need the Visual C++ Redistributable, which a freshly installed Windows does not have.

### How the code is ordered

It follows a hexagonal architecture: the rules in the middle know nothing about Windows, and everything outside reaches them through ports. That is what lets the tests do a whole check-up in memory, or kill one halfway.

| Folder | Contents | May use |
| --- | --- | --- |
| `domain` | The rules: shapes of the keys, risks in code, how urgent each finding is, how to cure it. Never touches the disk | Nothing |
| `app` | What the program does with them: goes through the files, asks git's own files, keeps the check-ups. `ports.blood` says what it needs from outside | `domain` |
| `adapters` | The real Windows behind those ports | `app`, `domain` |
| `cli` | The commands and the MCP server | `app`, `domain` |
| `window` | The window | All of them |
| `scripts` | `claude.ps1` keeps the API key and talks to Claude; `pick.ps1` shows the folder dialog | |
| `tests` | Tests from outside. Those of the Blood code are next to it, in `*_tests.blood` | |

Before sending a change:

```powershell
blood check
blood lint
blood test
powershell -NoProfile -ExecutionPolicy Bypass -File tests\layers_tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tests\claude_tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tests\commands_tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File tests\hidden_tests.ps1
```

## License

[MIT](LICENSE): use it, change it and share it, as long as you keep the notice.
