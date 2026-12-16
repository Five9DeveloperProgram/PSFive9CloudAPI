---
name: psfive9cloudapi
description: For Cowork users. Set up and use the PSFive9CloudAPI PowerShell module (Five9DeveloperProgram/PSFive9CloudAPI) to manage Five9 Contact Center domains through the Five9 Cloud REST API. Walks the user through installing or checking PowerShell, installing the module, and connecting with masked credentials. Then helps them write and fix their own scripts with the module's built-in functions for users, permissions, campaigns, campaign profiles, phone numbers, ANI groups, tags, schedules, email, digital assistance, and domain settings, always with a dry run and confirmation before any write. Use this skill whenever the user mentions Five9 Cloud API, PSFive9CloudAPI, Connect-Five9Cloud or any Five9Cloud function, Five9 domain configuration, bulk user or campaign changes, Five9 phone numbers or ANI groups, or wants to script Five9 administration in PowerShell, even if they never name the repo.
---

# PSFive9CloudAPI helper

**Skill version:** 2026-12-16 · built for PSFive9CloudAPI 2.2.2 · 163 functions

This skill gets a user from a bare machine to running Five9 domain administration tasks with the PSFive9CloudAPI PowerShell module, and then helps them write their own scripts with the functions the module already has. Many users are admins, not developers, so explain each step in plain language and confirm each step worked before moving on.

The repo is sample code, not an official Five9 resource, provided as-is under the MIT license (see `LICENSE` / `README.md`). Say so once, briefly, during setup, and remind the user to try changes in a non-production domain when one is available.

## Where things run (Cowork)

Our team uses Cowork, not Claude Code. Two facts shape everything below:

- **Claude's shell is a sandbox, not the user's computer.** Anything Claude runs happens in an isolated Linux environment. PowerShell, the module, and the user's Five9 login live on their own machine, separate from the sandbox, and the sandbox may not be able to reach Five9 at all.
- **Claude can only see folders the user shares.** Without a shared folder, Claude cannot read the cloned repo or save scripts where the user can find them.

So the working model is: Claude guides and writes, the user runs locally. Claude reads the repo and writes scripts into the shared folder. The user runs those scripts (or individual functions) in their own PowerShell session, where the module and login live, then pastes back output or errors. Credentials never leave the user's machine.

### Step 0: Get a folder into the chat

Do this before anything else. If no folder is connected, request one with the folder access tool (`mcp__cowork__request_cowork_directory`, load via ToolSearch if needed) and ask the user to pick or create a folder such as `Five9-Admin` in Documents. The repo can be cloned inside it, and generated scripts, CSV inputs, logs, and backups live beside it (`scripts/`, `input/`, `logs/`, `backups/`).

Then offer a one-time convenience: a project that points at this folder, so future sessions start with it already attached. Mention it once; do not insist. If they want it, give these steps:

1. In the navigation panel in Claude, click the "+" icon next to Projects.
2. In the "Create a project" dialog, name it "PSFive9CloudAPI" under "What are you working on?".
3. Click "Use a folder" and choose the folder where the repository was cloned (or its parent, such as `Five9-Admin`).
4. Leave "What are you trying to achieve?" blank. It looks optional, and this skill plus the repo's `README.md` already say what the project is for.
5. Leave Visibility on "Private" (public projects are disabled by the organization, and the folder may hold exports with customer data).
6. Click "Create project", then start new chats from inside that project.

## Source of truth

The repo changes. If it is cloned in the shared folder, read its `AGENTS.md` for shared conventions and safety rules (`CLAUDE.md` just points to it), `OBJECT_DEPENDENCIES.md` before any deletion, and `README.md` for install commands. Read the actual function file before using a function in a script: functions live under `public/<Area>_v2/` (for example `public/Users_v2/Copy-Five9CloudUser.ps1`), and lookups (`Resolve-*`) and plumbing (`Invoke-*`) are in `public/Helpers_v2/`.

If the repo is not available, use the **Function reference** at the end of this file, which is generated from the module source. When a detail matters and the source is not in reach, ask the user to run `(Get-Command <Name>).Parameters.Keys` or `(Get-Command <Name>).Definition` and paste the result.

On conflicts, follow `AGENTS.md` for policy and the current `.ps1` files for implementation details. Where `README.md` disagrees with the code (it shows passwords typed on the command line, and lists an `IN` region that `Connect-Five9Cloud` does not accept), follow the code and this skill. Never let a setup example override the safety rules.

Repo: https://github.com/Five9DeveloperProgram/PSFive9CloudAPI

## Is this skill current?

New functions are added to the module over time, and this file is updated with them. Copies of the skill that users uploaded themselves do not update on their own, so check once per chat, at the start, before the first task. If the skill is current, say nothing about the check, and don't repeat it later in the chat.

1. **This copy's version** is on the **Skill version** line under the title.
2. **The published version** is on the same line of `https://raw.githubusercontent.com/Five9DeveloperProgram/PSFive9CloudAPI/main/claude_skill.md`. Read just that line: use the web fetch tool, or if that is unavailable or refused, `curl -s --max-time 10 <that URL> | grep -m1 'Skill version'` in the sandbox. If neither works, skip this step quietly and rely on step 4. A clone in the shared folder is not a substitute, because it may be out of date itself.
3. **Compare.** Versions are dates (`YYYY-MM-DD`, with `.2`, `.3` for further releases on the same day). If the published one is later, tell the user once, in two or three lines: a newer version of the skill is available (give both versions, and the module version and function count if they differ), with the steps in "Updating the skill" below. Then carry on with their task; don't block it. For the rest of this chat, if you fetched the newer file, use its Function reference for function names and parameters, while every safety rule in this file still applies.
4. **Other signs this copy is behind**, which need no fetch:
   - The user's installed module is newer than the "built for" version on the Skill version line. The smoke test prints it, or the user can run `(Get-Module PSFive9CloudAPI -ListAvailable | Sort-Object Version -Descending | Select-Object -First 1).Version`.
   - A function exists on the user's machine (`Get-Command <Name>` finds it) but is missing from the Function reference.

   Either way, suggest updating the skill once, and in this chat work from the user's real function: ask them to run `(Get-Command <Name>).Definition` and paste it.

### Updating the skill

Give the user the steps that match how they got the skill:

- **Someone in their organization shared it with them**, or an owner added it for the whole organization: updates arrive automatically, so there is nothing to do. If they still see an old version, they should ask the person who shared it to upload the new one.
- **They uploaded it themselves:**
  1. Build the upload file. This downloads the latest skill from GitHub and saves `psfive9cloudapi.zip` to their Desktop (works in Windows PowerShell 5.1 and PowerShell 7):
     ```powershell
     $url = 'https://raw.githubusercontent.com/Five9DeveloperProgram/PSFive9CloudAPI/main/claude_skill.md'
     $zip = Join-Path ([Environment]::GetFolderPath('Desktop')) 'psfive9cloudapi.zip'
     [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
     $text = (Invoke-WebRequest -Uri $url -UseBasicParsing).Content
     Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
     if (Test-Path $zip) { Remove-Item $zip }
     $archive = [System.IO.Compression.ZipFile]::Open($zip, 'Create')
     $writer  = New-Object System.IO.StreamWriter(($archive.CreateEntry('psfive9cloudapi/SKILL.md')).Open(), (New-Object System.Text.UTF8Encoding($false)))
     $writer.Write($text); $writer.Dispose(); $archive.Dispose()
     "Saved $zip"
     ```
  2. In Claude, open **Customize > Skills**, click **...** next to `psfive9cloudapi`, and choose **Delete**.
  3. Click **+**, then **Create skill**, then **Upload a skill**, and choose `psfive9cloudapi.zip`.
  4. Start a new chat so the new version is used.

## Part 1: Environment setup

Complete Step 0 first. Detect the user's OS (ask if unclear). Every command in this part is for the user to run in their own PowerShell session, one at a time. Ask them to paste the output so you can confirm it worked. Check what is already installed before telling them to install anything.

### Check for PowerShell

The module supports **Windows PowerShell 5.1** and **PowerShell 7+**. Have the user run, in their current shell:

```powershell
$PSVersionTable.PSVersion
$Host.Name
```

- Windows already has Windows PowerShell 5.1 built in; that is enough. The Windows PowerShell console and **PowerShell ISE both work** with this module, and generated scripts are written so they can be opened in ISE and run with F5.
- macOS and Linux have no built-in PowerShell and need PowerShell 7+.

If PowerShell 7+ is needed and missing:

- **Windows**: `winget install --id Microsoft.PowerShell --source winget`, then open **PowerShell 7** (`pwsh`) from the Start menu.
- **macOS**: `brew install --cask powershell`, then run `pwsh`.

If company policy or administrator approval blocks installation, ask them to contact IT rather than bypassing the restriction. If a later step says "running scripts is disabled on this system", explain that the execution policy controls whether downloaded scripts may run, show `Get-ExecutionPolicy -List`, and suggest `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` only if their organization allows it.

### Install the module

Two options; check `README.md` for the current text since it may have changed:

1. **Installer script (recommended, no git needed)**:
   ```powershell
   irm 'https://raw.githubusercontent.com/Five9DeveloperProgram/PSFive9CloudAPI/main/Install-PSFive9CloudAPI.ps1' | iex
   ```
   It installs for the current user and the PowerShell edition running it. Windows PowerShell 5.1 and PowerShell 7 use different module folders, so a user who uses both runs it in each.
2. **Git clone + import (best if Claude needs to read the source)**:
   ```powershell
   git clone https://github.com/Five9DeveloperProgram/PSFive9CloudAPI.git
   cd PSFive9CloudAPI
   Import-Module ./PSFive9CloudAPI.psd1 -Force
   ```
   Clone into the shared folder from Step 0 so Claude can read the code through it. A git clone does not update itself; the user runs `git pull` to update. If git is a blocker, GitHub's "Download ZIP" works too.

Confirm the import worked:

```powershell
Import-Module PSFive9CloudAPI -Force
(Get-Command -Module PSFive9CloudAPI).Count
```

Expect about 170. If it is 0, or a function in the Function reference says "is not recognized", the module's export list is out of step with its files: have the user run `.\Update-Manifest.ps1` in the module folder (or rerun the installer) and import again.

**Updates.** Unless it is a git clone, `Connect-Five9Cloud` checks GitHub on every connect and updates the installed files when a newer version exists. Scripts in this workflow pass `-SkipUpdateCheck` so a live run uses exactly the code that was dry-run; the user connects once interactively, without that switch, when they want updates.

### Credentials: prefer the masked prompt

`Connect-Five9Cloud` takes `-Username`/`-Password`, or `-ClientId`/`-ClientSecret` for an OAuth service account. If `-Password` is left out, it falls back to `Read-Host`, which **shows the password on screen as it is typed**. So always prompt with `Get-Credential` (a masked dialog) and pass the values through:

```powershell
Import-Module PSFive9CloudAPI
$cred = Get-Credential -Message 'Five9 admin login'
Connect-Five9Cloud -Region us -Username $cred.UserName -Password $cred.GetNetworkCredential().Password
$cred = $null
```

For a service account, the user types the client ID as the user name and the secret as the password, and the script passes them to `-ClientId`/`-ClientSecret`. Never put a password or secret on a command line (it lands in shell history), in a script, or in chat. Do not read, log, or ask the user to paste their password, their credential object, `$global:Five9` (its `AuthParams` holds the password in plain text), the access token, or `Get-Five9CloudAuthHeader` output. If they paste any of these, tell them to change the password or revoke the secret.

**Smoke test** (read-only):

```powershell
Test-Five9CloudConnection
"Domain ID: $($global:Five9.DomainId)"
"API base:  $($global:Five9.ApiBaseUrl)"
"Module:    $((Get-Module PSFive9CloudAPI).Version)"
(Get-Five9CloudCampaignList).items.Count
```

`True`, a domain ID, and a campaign count mean credentials and connectivity work. Compare the module version with the "built for" version on this skill's Skill version line (see "Is this skill current?"). Ask for that output (redacted if it contains real customer data). When the session is done, `Remove-Variable Five9 -Scope Global` clears the stored login.

If anything fails, read the error, explain it plainly, and fix it before continuing:

| Symptom | Likely cause and fix |
|---|---|
| `Authentication failed` with a checklist | Wrong `-Region` first; then wrong password, locked account, or no Admin Console access. |
| `The term 'Connect-Five9Cloud' is not recognized` | Module not imported: `Import-Module PSFive9CloudAPI`. If not found, reinstall. |
| One function "is not recognized" but others work | Export list out of step: `.\Update-Manifest.ps1` in the module folder, then re-import. |
| `running scripts is disabled` | Execution policy; see above. |
| `Not connected. Run Connect-Five9Cloud first.` | Login failed earlier, or this is a new PowerShell window. |
| `API call failed [GET ...]` | The call reached Five9 and was refused: missing permission, wrong ID, or wrong region. |

## Part 2: Using the module

Supported task areas, roughly in order of how often they come up. The folder under `public/` says where to read the functions:

- **Users and access** (`Users_v2`, `Permissions_v2`, `Applications_v2`, `Circles_v2`, `IdPPolicy_v2`, `Verint_v2`, `Reason_Codes_v2`, `Reports_v2`). Create users, copy a template user's access (`Copy-Five9CloudUser` is the usual onboarding route), update profile fields, activate or deactivate, assign applications, permissions, circles, reason codes, canned reports, SSO/MFA, Verint. There is no function to add or remove a single skill on an existing user: say so, and suggest copying from a template user, the Admin Console, or a new function.
- **Campaigns and campaign profiles** (`Campaigns_v2`, `Prompts_v2`, `Dispositions_v2`, `Connectors_v2`). Read and update inbound/outbound/autodial campaigns, dialing settings, skills, connectors, scripts, hold and whisper prompts, call lists, and profiles; start, stop, and reset campaigns.
- **Phone numbers and caller ID** (`Numbers_v2`, `AniGroups_v2`). Credits and inventory, claiming and releasing numbers, campaign DNIS, user DIDs, ANI groups, ANI settings on campaign profiles.
- **Domain settings and organization** (`Domain_v2`, `Tags_v2`, `Digital_v2`). Domain and notification settings, internal calls, tags and tag scopes, schedules, email configurations, digital assistance, file destinations, and the configuration audit log (`Get-Five9CloudConfigEvents`).
- **Domain reporting / documentation.** "List objects → shape → CSV/JSON" scripts using the `Get-` functions. Read-only, so low risk, but exports hold customer data and belong in a private folder.

For each task, read the relevant function file(s) (or the Function reference) for exact parameter names and return values; don't guess them. When the user already has a script, edit it in their style rather than rewriting it. For a new script, write it into a `scripts/` folder beside the repo, not inside it, so an update never collides with the user's work; start from the **Script template** below. Scripts must never contain credentials; they prompt with `Get-Credential` as shown above. Give the user the exact command to run it (for example `.\scripts\update-timezones.ps1`, or open it in ISE and press F5), and ask for redacted output only. Do not run Five9 calls from the sandbox.

### How the functions behave (read before writing any call)

These are the things script authors trip over most. Copy-ready snippets for each are in **Patterns** below.

**Connecting.** Call `Connect-Five9Cloud` once per session (see Part 1). Tokens refresh automatically, so long scripts need no reconnect logic. On failure `$global:Five9` is left empty, so check `$global:Five9.AccessToken` before continuing.

**Name or ID.** Most functions accept a friendly name or an ID for their target (`-CampaignName` or `-CampaignId`, `-Username` or `-UserUID`). Pass one. A name costs an extra lookup call, so in loops look IDs up once (with a `Resolve-` function or from a list) and pass `-...Id`. A name that matches nothing prints "not found" and the function returns without doing anything.

**What comes back.** The most common source of script bugs. The Function reference's Output column says what each function returns:
- **Page envelopes** (most list functions, such as `Get-Five9CloudUserDetails` and `Get-Five9CloudCampaignList`): the records are in `.items`. Write `$users = @((Get-Five9CloudUserDetails).items)`. All pages are already fetched.
- **List of items**: use the result directly.
- **`Resolve-` functions**: an ID string, or `$null`.
- **Writes**: many return **nothing** on success and `$false` on failure; a few return nothing either way (`New-Five9CloudUser`, `Set-Five9CloudUserStatus`). They also print a success or failure line with `Write-Host`.

**Checking success.** Because writes often return nothing, don't test success with `if ($result)`. Use `if ($result -ne $false)` to catch outright failures and, when it matters, re-read the object with a `Get-` function to confirm the change landed.

**Errors.** The module doesn't throw on API errors. A failed call prints `API call failed [METHOD URI]` and returns `$false`, without the API's reason, so `try/catch` won't catch it. For the reason, check the Admin Console or `Get-Five9CloudConfigEvents`.

**Filters and fields.** List functions take `-Filter` and `-Fields`, using the syntax the module itself uses: `name=='Sales'`, `username=='jdoe@acme.com'`, nested fields like `campaignProfile.campaignProfileId=='123'`, lists with `tagId=in=(1,2,3)`, and `;` for AND. `-Fields 'useruid,name'` trims the response. Filtering on the server is much faster than pulling everything and using `Where-Object`.

**Updates only change what you pass.** Most `Set-` functions read the current object, change only the parameters supplied, and write it back. A few send only the fields passed (for example `Set-Five9CloudCampaignProfile`); if a field matters, check the source or re-read afterwards. To clear a value, pass an empty string or `$false` explicitly; for a `[switch]`, use `-Name:$false`.

**Pacing.** Every call waits about 250 ms, which keeps bulk scripts within Five9 rate limits, so no extra `Start-Sleep` is needed. A loop over 1,000 users takes several minutes. Don't speed it up with jobs, runspaces, or direct `Invoke-RestMethod`.

**Phone numbers** are normalized to `+1XXXXXXXXXX`, so any North American format works. Non-+1 numbers get mangled, except in the ANI group functions with `-NoNormalize`.

**PowerShell 5.1.** Scripts must run in Windows PowerShell 5.1: no `??`, `?.`, ternaries, or `ForEach-Object -Parallel`, and `return` rather than `exit` (exit closes ISE).

## Which domain? Confirm the target

The credentials the user enters at `Connect-Five9Cloud` decide which domain the script reaches. Don't infer the domain from a username or assume it is a sandbox: **there is no sandbox flag in this module**, and `AGENTS.md` says to treat every connected domain as production until proven otherwise.

- **Region is the one thing that must be set correctly up front.** `Connect-Five9Cloud` defaults `-Region` to `us`. Other values are `uk`, `eu`, and `ca`. Ask one short question the first time: "Is this domain in the US, or another region (UK, EU, or Canada)?" Skip it if they've already said. If a login fails on a domain the user says is valid, check the region first. `-Environment alpha` is only for Five9-internal test environments; the default is `prod`.
- Tell them to connect with a user that belongs to the target domain and has access to the Admin Console application. If login fails with the permissions checklist, that's the first thing to check.
- Before any write, show the user `$global:Five9.DomainId` and ask them to confirm it matches their intended target (they can compare it with the domain in the Admin Console) and whether it's production. Ask once, in one line, not as an interview. Scripts that write also compare the connected domain ID with an `$ExpectedDomainId` the user fills in after the dry run, and stop on a mismatch.
- For several domains, they reconnect (a new `Connect-Five9Cloud` call) with that domain's credentials each time.

## Safety: dry run, then confirm

The module has no `-WhatIf`, so the dry run is built into each script with a `$DryRun = $true` setting. Every write to a live domain (creating or modifying users, permissions, campaigns, profiles, numbers, ANI groups, tags, schedules, settings) follows this order, mirroring `AGENTS.md`'s guardrails:

1. **Validate the input.** Check the CSV or data for missing required fields, duplicates, and malformed values. Report problems and stop.
2. **Dry run.** Read the current domain state with the matching `Get-` function, compare it with the requested change, and show a plain summary: what will be created, updated, or skipped, with counts and a sample.
3. **Confirm.** Wait for an explicit yes, naming the domain ID and exactly what will change. A vague reply is not a yes. Before any `New-`, `Set-`, `Add-`, `Copy-`, `Remove-`, `Reset-`, `Start-`, or `Stop-` function runs against a live domain, stop and get explicit confirmation.
4. **Execute**, logging each result to a file in the shared folder (`logs/`).
5. **Verify.** Re-read the domain with the matching `Get-` function and confirm the changes landed. Report any failures with what is known.

A few extra notes specific to this module:

- **Read-only `Get-` functions are lower risk.** A user running one locally needs no write confirmation.
- **Some functions need a separate, explicit confirmation**, marked in the Function reference's Effect column:
  - `Add-Five9CloudPhoneNumber` and `New-Five9CloudNumberOrder` use number credits. State the total being claimed and the credits left afterwards.
  - `Remove-Five9CloudPhoneNumbers` releases numbers back to the carrier; they may not be recoverable.
  - `Start-`, `Stop-`, and `Reset-Five9CloudCampaign*` act on live calls and dialing lists immediately. Confirm timing.
  - `Set-Five9CloudUserStatus -Action Deactivate` removes agents' access at once.
- **Before deleting or releasing anything**, follow `OBJECT_DEPENDENCIES.md` in the repo: save the object's current definition to `backups/` with `ConvertTo-Json -Depth 20`, check what still references it with the related `Get-` functions, list what the module can't check (for example IVR scripts), and get a separate confirmation naming exactly what will be removed. An "in use" error from the API is a safety signal, not something to work around.
- **For bulk changes, try one first**, then have the user check it in the Admin Console before running the rest.
- **Flag production-critical requests**, and suggest Five9 Professional Services or the user's Technical Account Manager (TAM) instead of an ad hoc script, when a request implies running this sample code as part of a production integration, or a large change with compliance implications (for example recording settings).
- **Contributing to the module itself** (not just using it): match the existing function patterns described in `AGENTS.md`, keep each file's existing encoding (most are UTF-8 with BOM; a few older files are Windows-1252), and run `.\Update-Manifest.ps1` after adding, renaming, or removing a function.

## Debugging a user's script

| Symptom | Usual cause |
|---|---|
| A variable holds one object with `items` and `paging`, or `.name` is empty | Forgot `.items` on a list function |
| Script "succeeded" but nothing changed | Tested `if ($result)` on a function that returns nothing; re-read to check |
| `... not found` in red | Name doesn't match exactly, or wrong domain |
| `API call failed [PUT ...]` | API refused the change: permissions, invalid value, or an object in use. Check `Get-Five9CloudConfigEvents` |
| `Parameter set cannot be resolved` | Mixed parameters from different modes (two dialing modes, or `-AreaCode` with `-Random`) |
| `$false` passed to a switch is ignored | The parameter is `[switch]`; use `-Name:$false` |
| `Cannot validate argument on parameter` | Value outside the allowed set or range shown in the Function reference (for example `-DialingRatio` is 1-99) |
| Garbled `$.` or `$(.` in a pasted script | `$_` lost its underscore when copied through chat or email; retype it |

## Style

Keep replies short and concrete. Give one step at a time during setup and wait for the result. Answer the question asked; don't rebuild a user's script unless they want that. Show exact commands in code blocks, matched to the user's OS and PowerShell version, explain each new function briefly the first time it appears, and point out risky calls before the user runs them.

---

## Patterns

Copy-ready building blocks, all Windows PowerShell 5.1 compatible. Swap in the user's own names and check each function's parameters in the Function reference.

Copy-ready building blocks. All are Windows PowerShell 5.1 compatible. Swap in
the user's own names; check each function's parameters in the Function reference.


### 1. Connect

```powershell
Import-Module PSFive9CloudAPI -ErrorAction Stop

$cred = Get-Credential -Message 'Five9 admin login'
if (-not $cred) { return }
Connect-Five9Cloud -Region 'us' -SkipUpdateCheck `
    -Username $cred.UserName -Password $cred.GetNetworkCredential().Password
$cred = $null
if (-not $global:Five9 -or -not $global:Five9.AccessToken) { Write-Host 'Login failed.' -ForegroundColor Red; return }
Write-Host "Connected to domain $($global:Five9.DomainId)"
```

Service account (OAuth) instead of a user: put the client ID in the user name
box and the secret in the password box, then
`Connect-Five9Cloud -ClientId $cred.UserName -ClientSecret $cred.GetNetworkCredential().Password`.

Guard against the wrong domain before any write:
```powershell
$ExpectedDomainId = '123456'
if ($global:Five9.DomainId -ne $ExpectedDomainId) { Write-Host 'Wrong domain. Stopping.' -ForegroundColor Red; return }
```

### 2. Read lists (page envelopes)

```powershell
$users     = @((Get-Five9CloudUserDetails).items)
$campaigns = @((Get-Five9CloudCampaignList).items)
$inbound   = @($campaigns | Where-Object { $_.type -eq 'INBOUND' })
```
Wrapping in `@( )` keeps it an array even with zero or one result, so `.Count`
works. Inspect a record's fields before using them:
```powershell
$campaigns[0] | Format-List *
```

Functions whose Output says "list of items" return records directly:
```powershell
$configs = @(Get-Five9CloudEmailConfigurations)
```

### 3. Find one object

Server-side filter (fast, quiet when nothing matches):
```powershell
$u = @((Get-Five9CloudUserDetails -Filter "username=='jdoe@acme.com'").items) | Select-Object -First 1
if (-not $u) { Write-Host 'No such user.'; return }
```

Resolver (returns the ID or `$null`, prints "not found" when missing):
```powershell
$uid = Resolve-Five9CloudUserUID -Username 'jdoe@acme.com'
if (-not $uid) { return }
```

Several at once with `=in=` (the module uses this with IDs):
```powershell
$tagIds = @('101','102','103')
$tags = @((Get-Five9CloudDomainTags -Filter "tagId=in=($($tagIds -join ','))").items)
```

### 4. Names vs IDs in loops

Each name-based call does a lookup first. In a loop, resolve once:
```powershell
$skillId = Resolve-Five9CloudSkillId -SkillName 'Billing'
foreach ($c in $inbound) {
    $null = Add-Five9CloudCampaignSkill -CampaignId $c.campaignId -SkillId $skillId
}
```
Field names (`campaignId`, `userUID`, ...) differ per object type; check with
`Format-List *` (pattern 2).

### 5. Write and verify

```powershell
$r = Set-Five9CloudUserDetails -Username 'jdoe@acme.com' -Timezone 'America/New_York'
if ($r -eq $false) { Write-Host 'Update failed.' -ForegroundColor Red }

# Many writes return nothing on success, so confirm by re-reading:
$check = @((Get-Five9CloudUserDetails -Filter "username=='jdoe@acme.com'").items) | Select-Object -First 1
$check | Select-Object username, timezone
```
Do not use `try/catch` to detect API failures; the module prints and returns
`$false` instead of throwing.

To set a `[bool]` parameter to false, pass it explicitly:
`-MustChangePassword $false`. For a `[switch]`: `-NoWait:$false`.

### 6. Bulk from CSV with a dry run

```powershell
$DryRun = $true
$rows = @(Import-Csv '.\input\changes.csv')         # columns: Username,Timezone

$results = foreach ($row in $rows) {
    $u = @((Get-Five9CloudUserDetails -Filter "username=='$($row.Username)'").items) | Select-Object -First 1
    if (-not $u)                       { $status = 'SKIP: not found' }
    elseif ($u.timezone -eq $row.Timezone) { $status = 'SKIP: already set' }
    elseif ($DryRun)                   { $status = "WOULD CHANGE: $($u.timezone) -> $($row.Timezone)" }
    else {
        $r = Set-Five9CloudUserDetails -UserUID $u.userUID -Timezone $row.Timezone
        $status = if ($r -eq $false) { 'FAILED' } else { 'OK' }
    }
    [pscustomobject]@{ Username = $row.Username; Status = $status }
}
$results | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
$results | Export-Csv ".\logs\changes-$(Get-Date -Format yyyyMMdd-HHmmss).csv" -NoTypeInformation
```
Field names such as `timezone` come from the API; confirm them with pattern 2.

### 7. Export to CSV or JSON

```powershell
$users = @((Get-Five9CloudUserDetails).items)
$users | Select-Object username, firstName, lastName, email, status |
    Export-Csv '.\exports\users.csv' -NoTypeInformation
$users | ConvertTo-Json -Depth 20 | Set-Content '.\exports\users.json' -Encoding UTF8
```
Nested properties don't flatten into CSV; pick fields with `Select-Object` or use
JSON. Exports hold customer data: keep them private.

### 8. Back up before changing or deleting

```powershell
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
Get-Five9CloudOutboundCampaignDetails -CampaignName 'Collections' |
    ConvertTo-Json -Depth 20 | Set-Content ".\backups\Collections-$stamp.json" -Encoding UTF8
```

### 9. Campaign details

```powershell
# Everything about one campaign, all tabs combined:
$d = Get-Five9CloudInboundCampaignDetails -CampaignName 'Support'
# Only some tabs:
$d = Get-Five9CloudInboundCampaignDetails -CampaignName 'Support' -Include Skills,Numbers
# Every inbound campaign (these functions accept pipeline input):
$all = $inbound | Get-Five9CloudInboundCampaignDetails
```
Use `-Raw` when you need the untouched API responses.

Dialing mode changes pick one mode switch per call:
```powershell
Set-Five9CloudCampaignDialingSettings -CampaignName 'Collections' -Progressive -DialingRatio 50
```
Check allowed values for each mode's options in the Function reference or the source
before running; mixing options from different modes fails parameter binding.

### 10. Numbers

```powershell
Get-Five9CloudNumberCredits                     # e.g. DID_AVAILABLE
Get-Five9CloudNumberInventory -AreaCode 330,216 # Available per area code
# Uses credits: confirm with the user first. Quantity is per area code.
Add-Five9CloudPhoneNumber -AreaCode 330 -Quantity 2
Add-Five9CloudAniGroupNumber -AniGroupName 'Local Presence' -Ani '330-555-0100' -AreaCode 330
```
Any North American format works; the module normalizes to `+1XXXXXXXXXX`.
For non-+1 numbers use `-NoNormalize` where offered.

### 11. Tags

`Add-Five9CloudTagScope` shows its target parameters only after `-Scope`:
```powershell
Add-Five9CloudTagScope -Scope campaign -TagName 'Q4' -CampaignName 'Sales'
Add-Five9CloudTagScope -Scope user     -TagName 'Tier2' -Username 'jdoe@acme.com'
```

### 12. Audit log

```powershell
$events = @((Get-Five9CloudConfigEvents -StartDate (Get-Date).AddDays(-7) -TimeZoneOffset '-05:00').items)
$events | Select-Object -First 20 | Format-List *
```
Default window is the last 24 hours; set the offset to the user's timezone.
Useful for "who changed this" and for finding why a write failed.

### 13. Clean up

```powershell
Remove-Variable Five9 -Scope Global -ErrorAction SilentlyContinue
```

---

## Script template

Starting point for a new script that changes the domain. Fill in the TODOs; keep the connect block, domain guard, dry run, verify step, and cleanup. It expects to live in `scripts/` inside the shared folder, reading `input/` and writing `logs/` beside it.

```powershell
<#
    <TASK TITLE>
    Generated for PSFive9CloudAPI. Unsupported sample code; test in a
    non-production domain first when you can.

    HOW TO RUN
      1. Leave $DryRun = $true and run the script (F5 in ISE, or .\<name>.ps1).
      2. Review the plan it prints. Copy the domain ID it shows into
         $ExpectedDomainId.
      3. Set $DryRun = $false and run again to apply the changes.
    A log of every row's result is written to the logs folder.
#>

$BaseDir = if ($PSScriptRoot) { Split-Path $PSScriptRoot -Parent } else { (Get-Location).Path }   # Five9-Admin folder (script lives in scripts\)

# ============================== CONFIG ==============================
$Region           = 'us'     # us | uk | eu | ca
$Environment      = 'prod'   # prod | alpha
$ExpectedDomainId = ''       # required for a live run; copy from the dry run
$InputCsv         = Join-Path $BaseDir 'input\<input>.csv'
$LogDir           = Join-Path $BaseDir 'logs'
$DryRun           = $true    # $false applies changes
# ====================================================================

Import-Module PSFive9CloudAPI -ErrorAction Stop

# ---- Connect (password is masked and never written to disk) --------
$cred = Get-Credential -Message 'Five9 admin login (stays on this computer)'
if (-not $cred) { Write-Host 'Cancelled.'; return }
Connect-Five9Cloud -Region $Region -Environment $Environment -SkipUpdateCheck `
    -Username $cred.UserName -Password $cred.GetNetworkCredential().Password
$cred = $null
if (-not $global:Five9 -or -not $global:Five9.AccessToken) { Write-Host 'Login failed. Check region and credentials.' -ForegroundColor Red; return }

$domainId = $global:Five9.DomainId
Write-Host "Connected to domain ID: $domainId" -ForegroundColor Cyan

if (-not $DryRun) {
    if (-not $ExpectedDomainId) { Write-Host 'Set $ExpectedDomainId (from the dry run) before a live run.' -ForegroundColor Yellow; return }
    if ($domainId -ne $ExpectedDomainId) { Write-Host "Domain mismatch: connected to $domainId, expected $ExpectedDomainId. Nothing changed." -ForegroundColor Red; return }
}

# ---- 1. Validate input --------------------------------------------
if (-not (Test-Path $InputCsv)) { Write-Host "Input file not found: $InputCsv" -ForegroundColor Red; return }
$rows = @(Import-Csv -Path $InputCsv)
$required = @('Col1','Col2')   # TODO: required CSV columns
$missingCols = @($required | Where-Object { $rows.Count -gt 0 -and $rows[0].PSObject.Properties.Name -notcontains $_ })
if ($missingCols) { Write-Host "Missing column(s): $($missingCols -join ', ')" -ForegroundColor Red; return }

$problems = @()
# <row-level checks: blanks, duplicates, formats>
if ($problems) { $problems | ForEach-Object { Write-Host $_ -ForegroundColor Red }; Write-Host 'Fix the input and run again. Nothing changed.'; return }

# ---- 2. Plan (reads only) -----------------------------------------
$plan = foreach ($r in $rows) {
    # Read current state with Get-/Resolve- functions and decide the action.
    # Action: Create | Update | Skip ; Reason explains Skip.
    [pscustomobject]@{ Key = $r.Col1; Action = 'Create'; Reason = '' }   # TODO: Create | Update | Skip
}

Write-Host ''
Write-Host "PLAN for domain $domainId" -ForegroundColor Cyan
$plan | Group-Object Action | ForEach-Object { Write-Host ("  {0,-8} {1}" -f $_.Name, $_.Count) }
$plan | Select-Object -First 10 | Format-Table -AutoSize | Out-String -Width 200 | Write-Host

if ($DryRun) { Write-Host 'DRY RUN: nothing changed. Review the plan, set $ExpectedDomainId and $DryRun = $false to apply.' -ForegroundColor Yellow; return }

# ---- 3. Execute ---------------------------------------------------
if (-not (Test-Path $LogDir)) { New-Item -ItemType Directory -Path $LogDir | Out-Null }
$stamp   = Get-Date -Format 'yyyyMMdd-HHmmss'
$logPath = Join-Path $LogDir "task-$stamp.csv"   # TODO: name after the task
$results = @()

foreach ($p in $plan | Where-Object { $_.Action -ne 'Skip' }) {
    # TODO: call the module function, for example:
    #   $null = Add-Five9CloudCampaignSkill -CampaignName $p.Key -SkillId $skillId
    # Many functions return nothing on success, so verify by re-reading:
    $ok = $false   # TODO: set from a Get-/Resolve- call that shows the change is present
    $results += [pscustomobject]@{ Key = $p.Key; Action = $p.Action; Result = $(if ($ok) { 'OK' } else { 'FAILED' }) }
}
$results | Export-Csv -Path $logPath -NoTypeInformation

# ---- 4. Verify ----------------------------------------------------
$failed = @($results | Where-Object Result -ne 'OK')
Write-Host ''
Write-Host ("Done. OK: {0}  Failed: {1}  Log: {2}" -f ($results.Count - $failed.Count), $failed.Count, $logPath) -ForegroundColor Cyan
if ($failed) { $failed | Format-Table -AutoSize | Out-String -Width 200 | Write-Host }

# ---- Clean up: removes the stored login from this session ----------
Remove-Variable Five9 -Scope Global -ErrorAction SilentlyContinue
```

---

## Function reference

<!-- BEGIN FUNCTION REFERENCE (generated by tools/generate_function_reference.py; do not edit by hand) -->

Generated from the module source. If the user's installed version differs, the source wins: ask them to run `(Get-Command <Name>).Definition`.

- **Effect**: read = no changes; WRITE = changes configuration; DESTRUCTIVE / LIVE TRAFFIC / uses credits = confirm separately.
- **Parameters**: `*` = mandatory (within its parameter set). `(a\|b)` = allowed values, `(1-99)` = allowed range. Most functions accept a name *or* an ID for the target (`-CampaignName` or `-CampaignId`); pass one.
- **Output**: what the function writes to the pipeline. "page envelopes" means read `.items`. Detected automatically; spot-check the source when it matters.
- **⇢**: accepts objects piped from list functions by property name.

### Connection

| Function | Effect | Parameters | Output |
|---|---|---|---|
| `Connect-Five9Cloud` | read | Region (us\|uk\|eu\|ca), Environment (prod\|alpha), Username, Password, ClientId*, ClientSecret*, DomainId, SkipUpdateCheck [switch] | nothing; sets $global:Five9 (empty on failure) |
| `Test-Five9CloudConnection` | read | AutoReconnect [switch] | $true or $false |

### Phone numbers, ANI groups, and caller ID

| Function | Effect | Parameters | Output |
|---|---|---|---|
| `Get-Five9CloudAniGroupNumbers` | read | AniGroupId, AniGroupName, Fields, Sort, Order (ASC\|DESC), Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudAniGroups` | read | Fields, Sort, Order (ASC\|DESC), Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudCampaignNumbers` | read | CampaignId, CampaignName, Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudDomainNumbers` | read | none | page envelopes: read .items |
| `Get-Five9CloudNumberCredits` | read | none | one object of credit counts (e.g. DID_AVAILABLE) |
| `Get-Five9CloudNumberInventory` | read | AreaCode [array], NumberType (DID\|TFN), Country | one row per area code: AreaCode, State, Available, NumberType, Country |
| `Resolve-Five9CloudAniGroupId` | read | AniGroupName | ID, or $null if not found |
| `Resolve-Five9CloudAniId` | read | AniGroupId, Ani | ID, or $null if not found |
| `Resolve-Five9CloudPhoneNumberId` | read | PhoneNumberId, PhoneNumber | ID, or $null if not found |
| `New-Five9CloudNumberOrder` | WRITE, uses credits | AreaCode* [array], Quantity (1-1000), NumberType (DID\|TFN), Country | object with NumberOrderId and Status; $false on failure |
| `Add-Five9CloudAniGroupNumber` | WRITE | AniGroupId, AniGroupName, Ani*, AreaCode, NoNormalize [switch] | API response on success; $false on failure |
| `Add-Five9CloudCampaignNumber` | WRITE | CampaignId, CampaignName, Number* | nothing on success (prints a message); $false on failure |
| `Add-Five9CloudPhoneNumber` | WRITE, uses credits | AreaCode* [array], Random* [switch], Quantity (1-1000), NumberType (DID\|TFN), Country, NoWait [switch], TimeoutSeconds | claim result after polling; the bulkClaimId with -NoWait; $false on failure |
| `Set-Five9CloudCampaignProfileAniGroup` | WRITE | ProfileId, ProfileName, AniGroupId, AniGroupName, ContactFieldId, ContactFieldName, DefaultAni, ApplyAniGroupToManualCalls [bool], ApplyContactFieldToManualCalls [bool], AgentDidNumber [bool], TransfersAniGroupId, TransfersAniGroupName, TransfersContactFieldId, TransfersContactFieldName, DefaultAniForTransfers, DefaultAniForConferences, QueueCallbackAniSelection (USE_SPECIFIC_ANI\|USE_DOMAIN_DEFAULT_ANI\|USE_INBOUND_CAMPAIGN_DNIS), QueueCallbackDefaultAni | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudUserDID` | WRITE | UserUID, Username, DID | nothing on success (prints a message); $false on failure |
| `Remove-Five9CloudAniGroupNumber` | DESTRUCTIVE | AniGroupId, AniGroupName, Ani, AniId, NoNormalize [switch] | nothing (prints a message): verify by re-reading |
| `Remove-Five9CloudCampaignNumber` | DESTRUCTIVE | CampaignId, CampaignName, Number* | nothing on success (prints a message); $false on failure |
| `Remove-Five9CloudPhoneNumbers` | DESTRUCTIVE, releases numbers | PhoneNumbers* [array], CsvPath*, ColumnName | nothing on success (prints a message); $false on failure |

### Campaigns, campaign profiles, scripts, and prompts

| Function | Effect | Parameters | Output |
|---|---|---|---|
| `Get-Five9CloudCampaignAgentScript` | read | CampaignId, CampaignName | API response object |
| `Get-Five9CloudCampaignCallList` | read | CampaignId, CampaignName, CallListId* | API response object |
| `Get-Five9CloudCampaignCallLists` | read | CampaignId, CampaignName, PageCursor, PageLimit, CallListId | page envelopes: read .items |
| `Get-Five9CloudCampaignConnectors` | read | CampaignId, CampaignName, Sort, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudCampaignDetails` | read | CampaignId, CampaignName | API response object |
| `Get-Five9CloudCampaignDialingConfiguration` | read | CampaignId, CampaignName | API response object |
| `Get-Five9CloudCampaignDialingSettings` | read | CampaignId, CampaignName | API response object |
| `Get-Five9CloudCampaignHold` | read | CampaignId, CampaignName | API response object |
| `Get-Five9CloudCampaignList` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudCampaignPrioritization` | read | none | API response object |
| `Get-Five9CloudCampaignProfileDetails` ⇢ | read | ProfileId, ProfileName, Include (Dialing\|Ani\|Layout\|Dispositions\|Campaigns\|Tags) [array], Raw [switch], Kind, Key | one combined object per profile; -Raw for untouched API responses |
| `Get-Five9CloudCampaignProfiles` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudCampaignSkills` | read | CampaignId, CampaignName, Sort, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudCampaignTags` | read | CampaignId, CampaignName, Sort, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudCampaignWhisper` | read | CampaignId, CampaignName | API response object |
| `Get-Five9CloudConnectors` | read | ConnectorName | page envelopes: read .items |
| `Get-Five9CloudDispositionList` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudInboundCampaignDetails` ⇢ | read | CampaignId, CampaignName, Include (Recordings\|Skills\|Connectors\|Dispositions\|Digital\|Prompts\|Numbers\|Messaging\|Script\|Tags) [array], Raw [switch], Path, Key | one combined object per campaign (all tabs); -Raw for untouched API responses |
| `Get-Five9CloudOutboundCampaignDetails` ⇢ | read | CampaignId, CampaignName, Include (Dialing\|Lists\|Recordings\|Skills\|Connectors\|Dispositions\|Digital\|Prompts\|Messaging\|Script\|Tags) [array], Raw [switch], Path, Key | one combined object per campaign (all tabs); -Raw for untouched API responses |
| `Get-Five9CloudPrompts` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudScriptParameters` | read | ScriptId, ScriptName | API response object |
| `Get-Five9CloudScripts` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Resolve-Five9CloudCampaignDialingSettings` | read | CampaignId, CampaignName | ID, or $null if not found |
| `Resolve-Five9CloudCampaignId` | read | CampaignId, CampaignName | ID, or $null if not found |
| `Resolve-Five9CloudCampaignProfileId` | read | ProfileName | ID, or $null if not found |
| `Resolve-Five9CloudConnectorId` | read | ConnectorName | ID, or $null if not found |
| `Resolve-Five9CloudDispositionId` | read | DispositionId, DispositionName | ID, or $null if not found |
| `Resolve-Five9CloudPromptId` | read | PromptName | ID, or $null if not found |
| `Resolve-Five9CloudScriptId` | read | ScriptName | ID, or $null if not found |
| `New-Five9CloudAutodialCampaign` | WRITE | Name*, Description, CampaignProfileId, CampaignProfileName, Timezone, DefaultScriptId, UseContactPhoneAsAniForConference [switch], MaxNumOfLines, MaintenanceNotificationEmails [array], AutoRecord [switch], UserCanControlRecording [switch], RecordQueueCallbacks [switch], DisableRecordingFilenamePattern [switch], ContinueRecordTo3rdParty [switch], ContinueRecordOnHoldCaller [switch], ContinueRecordOnHoldAgent [switch], OverrideDomainTranscriptSettings [switch], ExportChatTranscripts [switch], ExportEmailTranscripts [switch], ExportSocialTranscripts [switch], DisableTranscriptFilenamePattern [switch], WrapupTimeLimit, WrapupSetAgentNotReady [switch], WrapupReasonCodeId, WrapupDispositionId | API response on success; $false on failure |
| `New-Five9CloudCampaign` | WRITE | CampaignDetails* | API response on success; $false on failure |
| `New-Five9CloudCampaignProfile` | WRITE | Name*, Description | API response on success; $false on failure |
| `New-Five9CloudInboundCampaign` | WRITE | Name*, Description, CampaignProfileId, CampaignProfileName, Timezone*, DefaultScriptId*, Extension, UseContactPhoneAsAniForConference [switch], MaxNumVoiceLines, MaxNumVivrSessions, MaxNumTextInteractions, InboundLineUtilizationThreshold, InboundLineUtilizationEmails [array], MaintenanceNotificationEmails [array], AutoRecord [switch], UserCanControlRecording [switch], RecordQueueCallbacks [switch], DisableRecordingFilenamePattern [switch], ContinueRecordTo3rdParty [switch], ContinueRecordOnHoldCaller [switch], ContinueRecordOnHoldAgent [switch], OverrideDomainTranscriptSettings [switch], ExportChatTranscripts [switch], ExportEmailTranscripts [switch], ExportSocialTranscripts [switch], DisableTranscriptFilenamePattern [switch], WrapupTimeLimit, WrapupSetAgentNotReady [switch], WrapupReasonCodeId, WrapupDispositionId | API response on success; $false on failure |
| `New-Five9CloudOutboundCampaign` | WRITE | Name*, Description, CampaignProfileId, CampaignProfileName, UseContactPhoneAsAniForConference [switch], MaintenanceNotificationEmails [array], AutoRecord [switch], UserCanControlRecording [switch], RecordQueueCallbacks [switch], DisableRecordingFilenamePattern [switch], ContinueRecordTo3rdParty [switch], ContinueRecordOnHoldCaller [switch], ContinueRecordOnHoldAgent [switch], OverrideDomainTranscriptSettings [switch], ExportChatTranscripts [switch], ExportEmailTranscripts [switch], ExportSocialTranscripts [switch], DisableTranscriptFilenamePattern [switch], WrapupTimeLimit, WrapupSetAgentNotReady [switch], WrapupReasonCodeId, WrapupDispositionId | API response on success; $false on failure |
| `Add-Five9CloudCampaignConnector` | WRITE | CampaignId, CampaignName, ConnectorName, ConnectorId | nothing (prints a message): verify by re-reading |
| `Add-Five9CloudCampaignSkill` | WRITE | CampaignId, CampaignName, SkillId* | nothing on success (prints a message); $false on failure |
| `Add-Five9CloudCampaignTag` | WRITE | CampaignId, CampaignName, TagId* | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudCampaignAgentScript` | WRITE | CampaignId, CampaignName, Script* | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudCampaignCSS` | WRITE | CampaignId, CampaignName, Content* | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudCampaignCallList` | WRITE | CampaignId, CampaignName, CallListId*, Order*, DialingPriority (1-99)*, DialingRatio (1-99)* | API response on success; $false on failure |
| `Set-Five9CloudCampaignDialingConfiguration` | WRITE | CampaignId, CampaignName, OutOfNumbersAlert* [bool], MaxQueueTime, UseTelemarketingMaxQueueTime1sec [bool], EnableTrainingMode [bool] | API response on success; $false on failure |
| `Set-Five9CloudCampaignDialingSettings` | WRITE | CampaignId, CampaignName, Predictive* [switch], Progressive* [switch], Power* [switch], Preview* [switch], Auto* [switch], ListDialingMode (listPenetration\|verticalDialing\|extendedStrategy), MinDurationBeforeRedialing, DialingPriority (1-99), DialingRatio (1-99), CallAnalysisMode (noAnalysis\|faxOnly\|faxAndAnsweringMachine), AmdVoiceDetectionLevel (20-100), AmdActionType (dropCall\|playPrompt\|startScript), AmdPlayPromptId, AmdPlayPromptMaxGreetingTime, AmdStartScriptId, QueueExpirationActionType (abandonCall\|playPrompt\|startScript), QueueExpirationPlayPromptId, QueueExpirationStartScriptId, ExtendedStrategy [bool], PreviewMinDurationBeforeRedialing, PreviewDialingPriority (1-99), PreviewDialingRatio (1-99), PreviewOptionsType (unlimited\|limited\|dialImmediately), LimitedPreviewActionType (dial\|switchAgentToNotReady), LimitedPreviewMaxTime, InterruptCalls [bool], InterruptSkillVoicemails [bool], AutoListDialingMode (listPenetration\|verticalDialing\|extendedStrategy), AutoMinDurationBeforeRedialing, VoiceDetectionLevel (20-100) | API response on success; $false on failure |
| `Set-Five9CloudCampaignHold` | WRITE | CampaignId, CampaignName, PromptName* | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudCampaignPrioritization` | WRITE | EnablePriority* [bool], EnableDialingRatio* [bool] | API response on success; $false on failure |
| `Set-Five9CloudCampaignProfile` | WRITE | ProfileId, ProfileName, Name, Description | API response on success; $false on failure |
| `Set-Five9CloudCampaignWhisper` | WRITE | CampaignId, CampaignName, PromptName* | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudInboundCampaign` | WRITE | CampaignId, CampaignName, Name, Description, CampaignProfileId, CampaignProfileName, Timezone, DefaultScriptId, Extension, UseContactPhoneAsAniForConference [switch], MaxNumVoiceLines, MaxNumVivrSessions, MaxNumTextInteractions, InboundLineUtilizationThreshold, InboundLineUtilizationEmails [array], MaintenanceNotificationEmails [array], AutoRecord [switch], UserCanControlRecording [switch], RecordQueueCallbacks [switch], DisableRecordingFilenamePattern [switch], ContinueRecordTo3rdParty [switch], ContinueRecordOnHoldCaller [switch], ContinueRecordOnHoldAgent [switch], OverrideDomainTranscriptSettings [switch], ExportChatTranscripts [switch], ExportEmailTranscripts [switch], ExportSocialTranscripts [switch], DisableTranscriptFilenamePattern [switch], WrapupTimeLimit, WrapupSetAgentNotReady [switch], WrapupReasonCodeId, WrapupDispositionId | nothing (prints a message): verify by re-reading |
| `Set-Five9CloudOutboundCampaign` | WRITE | CampaignId, CampaignName, Name, Description, CampaignProfileId, CampaignProfileName, UseContactPhoneAsAniForConference [switch], MaintenanceNotificationEmails [array], AutoRecord [switch], UserCanControlRecording [switch], RecordQueueCallbacks [switch], DisableRecordingFilenamePattern [switch], ContinueRecordTo3rdParty [switch], ContinueRecordOnHoldCaller [switch], ContinueRecordOnHoldAgent [switch], Byot [bool], OverrideDomainTranscriptSettings [switch], ExportChatTranscripts [switch], ExportEmailTranscripts [switch], ExportSocialTranscripts [switch], DisableTranscriptFilenamePattern [switch], WrapupTimeLimit, WrapupSetAgentNotReady [switch], WrapupReasonCodeId, WrapupDispositionId | nothing (prints a message): verify by re-reading |
| `Start-Five9CloudCampaign` | LIVE TRAFFIC | CampaignId, CampaignName | nothing on success (prints a message); $false on failure |
| `Start-Five9CloudCampaignIvrDebugger` | LIVE TRAFFIC | CampaignId, CampaignName, Channel (VOICE\|VISUAL\|CHAT\|EMAIL\|CASE)*, Variable*, Value* | API response on success; $false on failure |
| `Stop-Five9CloudCampaign` | LIVE TRAFFIC | CampaignId, CampaignName, Force [switch] | nothing on success (prints a message); $false on failure |
| `Reset-Five9CloudCampaign` | DESTRUCTIVE | CampaignId, CampaignName | nothing on success (prints a message); $false on failure |
| `Reset-Five9CloudCampaignAbandonedCallRate` | DESTRUCTIVE | CampaignId, CampaignName | nothing on success (prints a message); $false on failure |
| `Reset-Five9CloudCampaignCSS` | DESTRUCTIVE | CampaignId, CampaignName | API response on success; $false on failure |
| `Reset-Five9CloudCampaignDialingListPositions` | DESTRUCTIVE | CampaignId, CampaignName | nothing on success (prints a message); $false on failure |
| `Remove-Five9CloudCampaign` | DESTRUCTIVE | CampaignId, CampaignName | nothing on success (prints a message); $false on failure |
| `Remove-Five9CloudCampaignConnector` | DESTRUCTIVE | CampaignId, CampaignName, ConnectorName, ConnectorId | nothing (prints a message): verify by re-reading |
| `Remove-Five9CloudCampaignProfile` | DESTRUCTIVE | ProfileId, ProfileName | nothing on success (prints a message); $false on failure |
| `Remove-Five9CloudCampaignProfileTag` | DESTRUCTIVE | ProfileId, ProfileName, TagId* | nothing on success (prints a message); $false on failure |
| `Remove-Five9CloudCampaignSkill` | DESTRUCTIVE | CampaignId, CampaignName, SkillId* | nothing on success (prints a message); $false on failure |
| `Remove-Five9CloudCampaignSurvey` | DESTRUCTIVE | CampaignId, CampaignName | nothing on success (prints a message); $false on failure |
| `Remove-Five9CloudCampaignTag` | DESTRUCTIVE | CampaignId, CampaignName, TagId* | nothing on success (prints a message); $false on failure |

### Users and access

| Function | Effect | Parameters | Output |
|---|---|---|---|
| `Get-Five9CloudApplications` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudCannedReports` | read | PageCursor, PageLimit | page envelopes: read .items |
| `Get-Five9CloudCircleAttributeDetails` | read | circleID, Circlename, Scope (users\|roles\|application-sets\|skill-sets\|media-type-sets\|reason-code-sets)* | names (strings) |
| `Get-Five9CloudCircleDetails` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudDomainMFAPolicies` | read | none | API response object |
| `Get-Five9CloudIdpPolicyDetails` | read | Sort, Offset, Limit, PageCursor, Filter | page envelopes: read .items |
| `Get-Five9CloudPermissionList` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudPermissionSetDetails` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudPermissionSetUsers` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter, PermissionSet*, SetID | page envelopes: read .items |
| `Get-Five9CloudReasonCodeList` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudReasonCodeSetList` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudSkillUsers` | read | SkillId, SkillName, Sort, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudUserACLDetails` | read | UserUID, Username, Scope (permissions\|roles\|applicationSets\|applications\|circles)* | entries for the chosen -Scope (names for circles); all users when no user is given |
| `Get-Five9CloudUserCannedReports` | read | Username, UserUID, PageCursor, PageLimit | page envelopes: read .items |
| `Get-Five9CloudUserDetails` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudUserMigrationDetails` | read | Fields, Sort, Offset, Limit, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudUserProfiles` | read | Sort, PageCursor, PageLimit, UserProfileId | page envelopes: read .items |
| `Get-Five9CloudUserVMEmailSettings` | read | Username, UserUID | API response object |
| `Get-Five9CloudUserVerintDetails` | read | UserUID, Username, Suppress [switch] | API response object |
| `Resolve-Five9CloudCannedReport` | read | Report, ReportFolder | ID, or $null if not found |
| `Resolve-Five9CloudCircleID` | read | CircleName | ID, or $null if not found |
| `Resolve-Five9CloudIdPPolicyID` | read | IdpPolicy | ID, or $null if not found |
| `Resolve-Five9CloudPermissionID` | read | Permission | ID, or $null if not found |
| `Resolve-Five9CloudPermissionSetID` | read | PermissionSet | ID, or $null if not found |
| `Resolve-Five9CloudReasonCodeId` | read | ReasonCodeId, ReasonCodeName | ID, or $null if not found |
| `Resolve-Five9CloudReasonCodeSetID` | read | ReasonCodeSet | ID, or $null if not found |
| `Resolve-Five9CloudSkillId` | read | SkillId, SkillName | ID, or $null if not found |
| `Resolve-Five9CloudUserIDPPolicy` | read | Username | ID, or $null if not found |
| `Resolve-Five9CloudUserProfileId` | read | UserProfileName | ID, or $null if not found |
| `Resolve-Five9CloudUserUID` | read | Username | ID, or $null if not found |
| `Copy-Five9CloudUser` | WRITE | UserUID, Username, NewUsername*, FirstName*, LastName*, Email*, Status (ACTIVE\|INACTIVE), AutoMigration [switch], Extension, StartDate, HomeNumber, Locale, MobileNumber, PublicName, Timezone, WorkNumber, MustChangePassword [switch], SkipApplications [switch], SkipPermissions [switch], SkipRoles [switch], SkipAgentGroups [switch], SkipMediaTypes [switch], SkipSkills [switch], SkipCircles [switch], SkipReasonCodes [switch] | nothing on success (prints a message); $false on failure |
| `New-Five9CloudPermissionSet` | WRITE | Name*, Description | API response on success; $false on failure |
| `New-Five9CloudUser` | WRITE | Username*, FirstName*, LastName*, Email*, Status (ACTIVE\|INACTIVE), FederationID*, IdPPolicy, IdpPolicyId, Extension, StartDate, HomeNumber, Locale, MobileNumber, Timezone, WorkNumber | nothing, success or failure: verify by re-reading |
| `Add-Five9CloudCannedReportToUser` | WRITE | Username, UserUID, Report* [array], ReportFolder | nothing (prints a message): verify by re-reading |
| `Add-Five9CloudCircleToUser` | WRITE | Username*, UserUID, CircleName*, CircleID | nothing (prints a message): verify by re-reading |
| `Add-Five9CloudPermissionSetToUser` | WRITE | Username*, UserUID, PermissionSet*, SetID | nothing (prints a message): verify by re-reading |
| `Add-Five9CloudPermissionToSet` | WRITE | SetID*, Permission* | nothing (prints a message): verify by re-reading |
| `Add-Five9CloudReasonCodeSetToUser` | WRITE | Username*, UserUID, ReasonCodeSet*, SetID | nothing (prints a message): verify by re-reading |
| `Add-Five9CloudUserProfileToUser` | WRITE | Username [array], UserUID [array], UserProfileName, UserProfileId | nothing (prints a message): verify by re-reading |
| `Set-Five9CloudUserApplication` | WRITE | Username*, Application (adt\|web-java-admin\|scc-admin\|java-admin\|plus-supervisor\|admin-console\|plus-agent\|agent-assist\|reporting)* | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudUserDetails` | WRITE | UserUID, Username, FirstName, LastName, Email, Initials, MobileNumber, WorkNumber, HomeNumber, Timezone, Locale, StartDate, Extension, Mfa (on\|off), IdpFederationId, EmployeeId, CostCenter, Status, AvatarUrl, MustChangePassword [bool] | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudUserMfaPolicy` | WRITE | UserUID, Username, Remove [switch] | nothing (prints a message): verify by re-reading |
| `Set-Five9CloudUserPermission` | WRITE | UserUID, Username, PermissionID, Permission, Remove [switch] | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudUserSecurity` | WRITE | Username*, IdPPolicy*, FederationID* | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudUserStatus` | WRITE, deactivation is disruptive | Username [array], UserUID [array], Action (Activate\|Deactivate)* | nothing, success or failure: verify by re-reading |
| `Set-Five9CloudUserVMEmailSettings` | WRITE | Username, UserUID, CcEmailAddresses [array], AttachVoicemail [bool], EmbedCampaignProfileLayoutFields [bool], Remove [switch] | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudUserVerintSettings` | WRITE | Username, UserUID, Packages (
call-recording\|
call-recording.screen-recording\|
call-recording.quality-monitoring\|
call-recording.quality-monitoring.analytics-driven-quality\|
call-recording.speech-analytics\|
workforce-management\|
performance-management\|
call-recording.advanced-desktop-analytics
) [array], ScreenRecordingDomainName, ScreenRecordingLoginName | nothing (prints a message): verify by re-reading |
| `Remove-Five9CloudUserApplication` | DESTRUCTIVE | UserUID, Username, Application (adt\|web-java-admin\|scc-admin\|java-admin\|plus-supervisor\|admin-console\|plus-agent\|agent-assist\|reporting)* | nothing (prints a message): verify by re-reading |
| `Remove-Five9CloudUserTag` | DESTRUCTIVE | UserUID, Username*, Tag, TagId | nothing on success (prints a message); $false on failure |
| `Remove-Five9CloudUserVerintSettings` | DESTRUCTIVE | UserUID, Username | nothing (prints a message): verify by re-reading |

### Domain settings, tags, schedules, email, digital assistance, audit log

| Function | Effect | Parameters | Output |
|---|---|---|---|
| `Get-Five9CloudConfigEvents` | read | Sort, StartDate, EndDate, TimeZoneOffset | page envelopes: read .items |
| `Get-Five9CloudDigitalAssistance` | read | Sort, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudDomainSettings` | read | none | API response object |
| `Get-Five9CloudDomainTags` | read | Sort, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudDomainVerintPackages` | read | none | list of packages |
| `Get-Five9CloudEmailConfigurations` | read | EmailConfigurationId | one configuration (with -EmailConfigurationId) or a list of configurations |
| `Get-Five9CloudEmailNotificationSettings` | read | none | API response object |
| `Get-Five9CloudFileDestinations` | read | Name | one row per destination: File Destination, Protocol, Default For, Hostname, Username, In Use, DestinationId (-Name accepts wildcards) |
| `Get-Five9CloudInternalCallsSettings` | read | none | API response object |
| `Get-Five9CloudSchedules` | read | Sort, PageCursor, PageLimit, Filter | page envelopes: read .items |
| `Get-Five9CloudServiceAccount` | read | none | list of service accounts |
| `Get-Five9CloudUtilizationSettings` | read | none | API response object |
| `Resolve-Five9CloudAgentGroupId` | read | AgentGroupId, AgentGroupName | ID, or $null if not found |
| `Resolve-Five9CloudContactFieldId` | read | FieldId, FieldName | ID, or $null if not found |
| `Resolve-Five9CloudDataTableId` | read | DataTableId, DataTableName | ID, or $null if not found |
| `Resolve-Five9CloudDomainAssistance` | read | AssistanceName | ID, or $null if not found |
| `Resolve-Five9CloudDomainTag` | read | TagName | ID, or $null if not found |
| `Resolve-Five9CloudEmailConfigurationId` | read | Email, Type | ID, or $null if not found |
| `Resolve-Five9CloudScheduleId` | read | ScheduleName | ID, or $null if not found |
| `Resolve-Five9CloudServiceAccountId` | read | ServiceAccountName | ID, or $null if not found |
| `Resolve-Five9CloudSpeedDialId` | read | SpeedDialId, SpeedDialCode | ID, or $null if not found |
| `New-Five9CloudSchedule` | WRITE | Name*, Description, DefaultScriptId*, ActionScriptId*, ActionDestination*, ActionReject* [switch], ScriptParameterNames [array], ScriptParameterValues [array] | API response on success; $false on failure |
| `Add-Five9CloudDigitalAssistance` | WRITE | Name*, Response*, RichTextOption (RichTextEmailOnly\|RichControlsMessaging\|NoRichText)* | API response on success; $false on failure |
| `Add-Five9CloudTagScope` | WRITE | Scope (user\|campaign\|skill\|data-table\|agent-group\|speed-dial\|phone-number\|permission)*, Name, TagId (dynamic), TagName (dynamic), Username (dynamic), UserUID (dynamic), CampaignName (dynamic), CampaignId (dynamic), SkillName (dynamic), SkillId (dynamic), DataTableName (dynamic), DataTableId (dynamic), AgentGroupName (dynamic), AgentGroupId (dynamic), SpeedDialCode (dynamic), SpeedDialId (dynamic), PhoneNumber (dynamic), PhoneNumberId (dynamic) | nothing (prints a message): verify by re-reading |
| `Set-Five9CloudDigitalAssistance` | WRITE | AssistanceName*, Response*, RichTextOption (RichTextEmailOnly\|RichControlsMessaging\|NoRichText)* | nothing on success (prints a message); $false on failure |
| `Set-Five9CloudEmailConfiguration` | WRITE | EmailConfigurationId, Email, Type (INBOUND\|OUTBOUND), NewEmail, Protocol (IMAP\|IMAPS\|POP3\|POP3S\|EXCHANGE\|EXCHANGE_WEBMAIL\|GRAPH\|SMTP), ServerHost, Port, Timeout, ConnectionTimeout, CheckServerIdentity [bool], SaveProcessedEmail [bool], ReplyToHeaders [bool], AutoPushbackEmail [bool], AutoPushback4LoggedinUsers [bool], AutoPushbackInterval, ServiceAccountId, ServiceAccountName | API response on success; $false on failure |
| `Set-Five9CloudEmailNotificationSettings` | WRITE | LineUtilizationNotificationEmails [array], MaintenanceNotificationEmails [array], PstnLoginNotificationEmails [array] | API response on success; $false on failure |
| `Set-Five9CloudInternalCallsSettings` | WRITE | TransferTimedOutInternalCalls [bool], InternalCallTimeout (0-3599) | API response on success; $false on failure |
| `Set-Five9CloudSchedule` | WRITE | ScheduleId, ScheduleName, Name, Description, DefaultScriptId, ActionScriptId, ActionDestination*, ActionReject* [switch], ScriptParameterNames [array], ScriptParameterValues [array] | API response on success; $false on failure |
| `Remove-Five9CloudDigitalAssistance` | DESTRUCTIVE | AssistanceId, AssistanceName | nothing on success (prints a message); $false on failure |
| `Remove-Five9CloudSchedule` | DESTRUCTIVE | ScheduleId, ScheduleName | nothing on success (prints a message); $false on failure |

<!-- END FUNCTION REFERENCE -->
