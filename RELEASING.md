# Releasing NepaliDateTime (Raku)

This guide covers cutting a new release of `NepaliDateTime` on GitHub and publishing it to the Raku (`zef`) ecosystem via `fez`.

## One-Time Setup (`fez`)

Install `fez` and authenticate under the `zef:sumankhanal` authority:

```bash
zef install fez
fez register   # first time only, or: fez login
```

Verify your identity with:

```bash
fez whoami
```

## Release Checklist

### 1. Bump the Version Consistently

Choose the next SemVer version (for example, `0.0.2` or `0.1.0`) and update it in all of the following places:

1. `META6.json` — `"version": "X.Y.Z"`
2. All 6 module files under `lib/` — `:ver<X.Y.Z>`:
   - `lib/NepaliDateTime.rakumod`
   - `lib/NepaliDateTime/Data.rakumod`
   - `lib/NepaliDateTime/Dateish.rakumod`
   - `lib/NepaliDateTime/Date.rakumod`
   - `lib/NepaliDateTime/DateTime.rakumod`
   - `lib/NepaliDateTime/Exceptions.rakumod`
3. `Changes` — add a dated entry summarizing all changes since the previous release.

Quick check that no stale version string remains:

```bash
grep -rn "ver<" lib/
grep -n '"version"' META6.json
```

### 2. Run the Full Test Suite & Validate Metadata

```bash
zef test .
raku -Ilib examples/demo.raku
python3 -m json.tool META6.json > /dev/null
```

Ensure all 7 `.rakutest` files pass and `git status` has no untracked `.precomp` or temporary files.

### 3. Commit, Push, and Verify CI

```bash
git add META6.json Changes lib/
git commit -m "Release vX.Y.Z"
git push origin main
```

Wait for all three GitHub Actions workflows (**Linux CI**, **macOS CI**, and **Windows CI**) to complete with green status.

### 4. Tag and Create a GitHub Release

Create an annotated tag matching the version with a leading `v`:

```bash
git tag -a vX.Y.Z -m "Release vX.Y.Z"
git push origin vX.Y.Z
```

Then create a GitHub Release for `vX.Y.Z` on <https://github.com/sumanstats/Raku-NepaliDateTime/releases> using the release notes from `Changes`.

### 5. Publish to the Raku Ecosystem (`zef` via `fez`)

Review the distribution metadata and file list:

```bash
fez review
```

Upload directly with `fez`:

```bash
fez upload
```

#### Windows / Manual Tarball Upload (`--file`)

On Windows, `fez`'s default `Fez::Util::Pkg` / `Fez::Util::Zlib` bundler can fail with `Cannot locate native library ... error 0x7e`. To bypass the built-in bundler cleanly on any platform, build a clean tarball of tracked files with `git archive` and pass it to `fez upload --file=...`:

```bash
git archive --format=tar.gz --prefix=NepaliDateTime-X.Y.Z/ -o NepaliDateTime-X.Y.Z.tar.gz HEAD
fez upload --file=NepaliDateTime-X.Y.Z.tar.gz
```

`git archive` includes only tracked files (no `.git`, no `.precomp`) with the `NepaliDateTime-X.Y.Z/` top-level directory expected by `fez`. Remove the local `.tar.gz` after uploading.

After a few minutes, verify installation from the ecosystem:

```bash
zef update
zef install NepaliDateTime
```
