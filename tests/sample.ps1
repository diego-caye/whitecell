# Makes an invented online bakery with everything wrong, to try WhiteCell on it:
#
#   powershell -ExecutionPolicy Bypass -File tests\sample.ps1 C:\sample
#   bin\whitecell.exe check C:\sample
#
# With -Cured it then follows the steps that WhiteCell gives for each finding, so a second check-up shows the
# difference. Every key is made up on the spot and opens nothing. It needs git.
param([Parameter(Mandatory)][string]$Folder, [switch]$Cured)
$ErrorActionPreference = 'Stop'
$shop = Join-Path $Folder 'bakery'; $notes = Join-Path $Folder 'notes'
$letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'
$random = New-Object Random

function New-Text([int]$n, [string]$from = $letters) { -join (1..$n | ForEach-Object { $from[$random.Next($from.Length)] }) }
function Set-File([string]$path, [string]$text) {
    [void](New-Item -ItemType Directory -Force (Split-Path $path))
    [IO.File]::WriteAllText($path, $text.Replace("`r`n", "`n"))
}
function Invoke-Git { & git.exe -C $shop -c user.name=Ana -c user.email=ana@example.com -c core.autocrlf=false -c commit.gpgsign=false @args; if ($LASTEXITCODE) { throw "git $args" } }
function New-Keys {
    @{
        stripe = 'sk_live_' + (New-Text 24); openai = 'sk-proj-' + (New-Text 64); claude = 'sk-ant-api03-' + (New-Text 95)
        github = 'ghp_' + (New-Text 36); google = 'AIza' + (New-Text 35); slack = 'xoxb-' + (New-Text 12 '0123456789') + '-' + (New-Text 24)
        aws = 'AKIA' + (New-Text 16 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'); awsSecret = New-Text 40; database = New-Text 18
    }
}
$k = New-Keys

if (-not $Cured) {
    if (Test-Path $Folder) { throw "$Folder already exists. Choose another folder." }
    Set-File "$shop\.env" @"
STRIPE_SECRET_KEY=$($k.stripe)
DATABASE_URL=postgres://bakery:$($k.database)@db.sweetbakery.io:5432/shop
OPENAI_API_KEY=$($k.openai)
"@
    Set-File "$shop\src\recipes.js" @"
import Anthropic from "@anthropic-ai/sdk";

const claude = new Anthropic({ apiKey: "$($k.claude)" });

export const suggest = (leftovers) => claude.messages.create({
  model: "claude-haiku-5-5", max_tokens: 500,
  messages: [{ role: "user", content: "A cake with: " + leftovers }],
});
"@
    Set-File "$shop\src\photos.js" @"
import { S3Client } from "@aws-sdk/client-s3";

export const photos = new S3Client({
  region: "eu-west-1",
  credentials: { accessKeyId: "$($k.aws)", secretAccessKey: "$($k.awsSecret)" },
});
"@
    Set-File "$shop\docker-compose.yml" @"
services:
  shop:
    build: .
    environment:
      - GITHUB_TOKEN=$($k.github)
      - SLACK_BOT_TOKEN=$($k.slack)
"@
    Set-File "$shop\deploy\server.pem" ("-----BEGIN RSA PRIVATE KEY-----`n" + (-join (1..12 | ForEach-Object { (New-Text 64) + "`n" })) + "-----END RSA PRIVATE KEY-----`n")
    Set-File "$shop\api\orders.py" @'
import hashlib, os, requests, yaml
from flask import Flask, request
from db import db

app = Flask(__name__)

@app.route("/orders")
def orders():
    who = request.args["customer"]
    return db.execute(f"SELECT * FROM orders WHERE customer = '{who}'").fetchall()

@app.route("/label")
def label():
    os.system("print-label " + request.args["order"])
    return "ok"

def pay(order):
    return requests.post("https://pay.sweetbakery.io/charge", json=order, verify=False)

def sign_up(name, password):
    db.save(name, hashlib.md5(password.encode()).hexdigest())

def menu(text):
    return yaml.load(text, Loader=yaml.Loader)

app.run(host="0.0.0.0", debug=True)
'@
    Set-File "$shop\firestore.rules" @'
service cloud.firestore {
  match /databases/{db}/documents {
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
'@
    Set-File "$shop\web\Review.jsx" "export const Review = ({ review }) => (`n  <p dangerouslySetInnerHTML={{ __html: review.text }} />`n);`n"
    Set-File "$shop\.gitignore" "*.log`nnode_modules/`n"
    Set-File "$shop\server.log" "2026-12-30 09:14:02 starting`n2026-12-30 09:14:03 maps key=$($k.google)`n2026-12-30 09:14:03 listening on 8080`n"
    Set-File "$notes\new laptop.txt" "Things to copy to the new laptop`n`n- photos of the cakes`n- the github token: ghp_$(New-Text 36)`n- wifi of the shop is on the fridge`n"
    Set-File "$notes\chat with the web guy.txt" "Ana: which key do I put for the payments?`nLeo: use this one, sk_live_$(New-Text 24)`nAna: thanks!!`n"
    & git.exe init -q $shop; if ($LASTEXITCODE) { throw 'git init' }
    Invoke-Git remote add origin https://git.sweetbakery.io/ana/bakery.git
    Invoke-Git add -A
    Invoke-Git commit -q -m 'The shop'
    # As git leaves it after sending the project, without sending anything.
    Invoke-Git update-ref refs/remotes/origin/main HEAD
    "Made in $Folder"
    return
}

if (-not (Test-Path "$shop\.git")) { throw "Make it first, without -Cured." }
# 1. New keys, only in a .env that git does not keep.
Invoke-Git rm -q --cached .env deploy/server.pem
Set-File "$shop\.gitignore" "*.log`nnode_modules/`n.env`n*.pem`n"
Set-File "$shop\.env" @"
STRIPE_SECRET_KEY=$($k.stripe)
DATABASE_URL=postgres://bakery:$($k.database)@db.sweetbakery.io:5432/shop
OPENAI_API_KEY=$($k.openai)
ANTHROPIC_API_KEY=$($k.claude)
AWS_ACCESS_KEY_ID=$($k.aws)
AWS_SECRET_ACCESS_KEY=$($k.awsSecret)
GITHUB_TOKEN=$($k.github)
SLACK_BOT_TOKEN=$($k.slack)
"@
Remove-Item "$shop\deploy\server.pem"
# 2. The code reads them from there.
Set-File "$shop\src\recipes.js" @'
import Anthropic from "@anthropic-ai/sdk";

const claude = new Anthropic({ apiKey: process.env.ANTHROPIC_API_KEY });

export const suggest = (leftovers) => claude.messages.create({
  model: "claude-haiku-5-5", max_tokens: 500,
  messages: [{ role: "user", content: "A cake with: " + leftovers }],
});
'@
Set-File "$shop\src\photos.js" @'
import { S3Client } from "@aws-sdk/client-s3";

// It takes the keys from the environment by itself.
export const photos = new S3Client({ region: "eu-west-1" });
'@
Set-File "$shop\docker-compose.yml" "services:`n  shop:`n    build: .`n    env_file: .env`n"
# 3. The weak spots.
Set-File "$shop\api\orders.py" @'
import os, subprocess, requests, yaml
from argon2 import PasswordHasher
from flask import Flask, request
from db import db

app = Flask(__name__)

@app.route("/orders")
def orders():
    return db.execute("SELECT * FROM orders WHERE customer = ?", (request.args["customer"],)).fetchall()

@app.route("/label")
def label():
    order = int(request.args["order"])
    subprocess.run(["print-label", str(order)], check=True)
    return "ok"

def pay(order):
    return requests.post("https://pay.sweetbakery.io/charge", json=order)

def sign_up(name, password):
    db.save(name, PasswordHasher().hash(password))

def menu(text):
    return yaml.safe_load(text)

app.run(host="0.0.0.0")
'@
Set-File "$shop\firestore.rules" @'
service cloud.firestore {
  match /databases/{db}/documents {
    match /orders/{order} {
      allow read, write: if request.auth.uid == resource.data.customer;
    }
  }
}
'@
Set-File "$shop\web\Review.jsx" "export const Review = ({ review }) => <p>{review.text}</p>;`n"
# 4. The copies left behind.
Remove-Item "$shop\server.log"
Set-File "$notes\new laptop.txt" "Things to copy to the new laptop`n`n- photos of the cakes`n- wifi of the shop is on the fridge`n"
Set-File "$notes\chat with the web guy.txt" "Ana: which key do I put for the payments?`nLeo: I will tell you in person`nAna: thanks!!`n"
Invoke-Git add -A
Invoke-Git commit -q -m 'Keys out of the project, and the weak spots fixed'
"Cured in $Folder"
