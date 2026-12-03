`dotnet new` template pack. Nothing here is compiled: `TemplateMenagerie.csproj` only packs `templates/**` as `content` (`Compile Remove="**\*"`, `IncludeBuildOutput=false`). Do not add source files, project references, or a build step.

Verify by installing and instantiating, never by `dotnet build`:

```sh
dotnet new install .   # re-run after every edit; stale install hides changes
dotnet new bitcrafter-buildprops -o /tmp/t --treatWarningsAsErrors false --enableCpm false -au X -c Y
```

## Commits and branches

MUST follow `CONTRIBUTING.md`: Conventional Commits on every commit, `feature/<scope>` branches, one concern per PR. The type list lives there — pick from it, do not invent types.

## Content tokens are the CLI contract

- `John Doe`, `Acme Inc`, `1999`, `01/01/1999` in content files are `symbols[].replaces` placeholders. Keep them literal; any other occurrence of those strings in content is silently overwritten.
- `<!--#if (sym) -->` … `<!--#endif -->` are template conditionals, stripped from output. Keep the XML-comment form or directives ship to users.
- Flags derive from the symbol name (`treatWarningsAsErrors` → `-tr`); `shortName` at symbol level is ignored. README documents `--twae`/`--cpm`, which do not exist — fix when touching that area.

## Keep in sync

- Root `.editorconfig` and `templates/editorconfig/.editorconfig` hold the same rule set; style changes go in both.
- README parameter list MUST match `dotnet new bitcrafter-buildprops -h`.

## Adding a template

`templates/<name>/.template.config/template.json` + content, unique `identity`/`shortName`, `"type": "item"`; then add a README section.
