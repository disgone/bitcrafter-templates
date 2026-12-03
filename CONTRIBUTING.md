# Contributing

## Commits

[Conventional Commits](https://www.conventionalcommits.org/): `type(scope): summary`, imperative mood, lower case, no trailing period.

| type | use for |
| --- | --- |
| `feat` | anything users receive: a new template, a new symbol, a new output file |
| `fix` | template output that is broken or wrong |
| `build` | packaging, `.csproj`, `Directory.*.props`, SDK and tooling changes |
| `docs` | README, CONTRIBUTING, comments |
| `refactor` | restructuring with no change to output |
| `chore` | repo housekeeping that touches no template output |
| `ci` | workflows |

Scope is optional and names the template: `feat(editorconfig): add .NET 11 rules`.

A breaking change gets `!` after the type or scope plus a `BREAKING CHANGE:` footer. For a template pack that means a renamed `shortName`, a removed or renamed symbol, or a changed output file name — each one breaks scripted `dotnet new` invocations:

```
feat(buildprops)!: reverse the enableCpm default

BREAKING CHANGE: CPM is now off by default; pass --enableCpm to opt in.
```

## Branches and pull requests

Branch from `main` as `feature/<scope>`, open a pull request into `main`, one concern per PR.

## Verifying a change

Templates are not compiled, so `dotnet build` says nothing about whether they generate correctly. Run the check CI runs:

```sh
./verify-templates.sh
```

It reinstalls the pack, instantiates every template down each option path, asserts the generated files and replacement tokens, packs, and asserts the package carries only template content. Run `dotnet new uninstall .` first if you edited content and the output looks stale.

## Editing template content

Content files carry replacement tokens (`John Doe`, `Acme Inc`, `1999`, `01/01/1999`) and `<!--#if (sym) -->` conditionals. See `AGENTS.md` for the traps around them.
