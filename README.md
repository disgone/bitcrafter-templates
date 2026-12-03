# Project & Item Templates

A curated set of .NET templates for bootstrapping projects and configs. Built around my workflow, but easy to fork or adapt.

> **Personal utility, no warranty.** This is open source so you can read it, fork it, and learn from it — it is a personal tool maintained in the open, not a supported product. There is no support commitment and no promise it fits your needs. Breaking changes can land in any release, including one that only moves the patch version: if you need stability, install from a tag or a pinned commit rather than tracking `main`. Provided under the [MIT license](LICENSE), without warranty of any kind.

## Prerequisites

- [.NET SDK](https://dotnet.microsoft.com/download)

## Installation

### Manual

1. Clone the repo:
   ```sh
   git clone https://github.com/disgone/bitcrafter-templates.git
   ```

2. Go to the repo directory:
   ```sh
   cd bitcrafter-templates
   ```

3. Install the templates:
   ```sh
   dotnet new install .
   ```

## Usage

Once installed, use the templates with `dotnet new`.

### See Available Templates

```sh
dotnet new list
```

### Create a Project

```sh
dotnet new bitcrafter-buildprops
```

With optional metadata:

```sh
dotnet new bitcrafter-buildprops -au "Janet Doe" -c "Some Company, LLC"
```

## Templates

### `bitcrafter-editorconfig`

Adds a `.editorconfig` file to help keep code style consistent across your projects.

### `bitcrafter-buildprops`

Creates a `Directory.Build.props` file with common project settings, designed to centralize build configurations:

-   **Assembly Metadata**: Configures common assembly information like authors, company, and copyright.
-   **Code Analysis**: Enables .NET analyzers and enforces code style in build. By default, build warnings are treated as errors.
-   **Deterministic Builds**: Ensures reproducible builds by setting the `Deterministic` property to `true`.
-   **Source Link**: Conditionally enables Source Link properties for projects intended to be packed as NuGet packages, improving debugging experience.
-   **Central Package Management (CPM)**: Optionally enables CPM for the solution, promoting consistent package versioning. When enabled, a `Directory.Packages.props` is emitted alongside `Directory.Build.props` to hold the `PackageVersion` items; set it to `false` to skip both.

**Usage with optional parameters:**

```sh
dotnet new bitcrafter-buildprops -au "Janet Doe" -c "Some Company, LLC" --treat-warnings-as-errors false --enable-cpm false
```

**Parameters:**
-   `-au` or `--authors`: Sets the 'Authors' assembly metadata.
-   `-c` or `--company`: Sets the 'Company' assembly metadata.
-   `--treat-warnings-as-errors`: Set to `true` (default) to treat build warnings as errors, or `false` to allow warnings.
-   `--enable-cpm`: Set to `true` (default) to enable Central Package Management, or `false` to disable.

Boolean options default to `true`, so a bare flag means `true`; pass the value explicitly to turn one off (`--enable-cpm false`).