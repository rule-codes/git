# git

Use this package when a Swift tool needs to drive the installed git on a local repository: clone, fetch, commit, check out, and read back state such as the current commit, ancestry, status and file list as typed values.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/git", branch: "main")`
- `.product(name: "Git", package: "git")`
- `.product(name: "Git Client", package: "git")`
- `.product(name: "Git Command", package: "git")`
- `.product(name: "Git Hosting", package: "git")`
- `.product(name: "Git Hosting Client", package: "git")`
- `.product(name: "Git JSON", package: "git")`, which needs `traits: ["JSON"]` on the `.package` line

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

Module `XML` here has the same name as the one of apple/swift-mmio, and no alias is known to build both into one app.

## Products

- `Git` (library)
- `Git Client` (library)
- `Git Command` (library)
- `Git Hosting` (library)
- `Git Hosting Client` (library)
- `Git JSON` (library)

## Traits

- `JSON`
- `Checkouts`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Git

- `Git` (enum)
- `Git.Branch` (struct)
- `Git.Branch.Error` (enum)
- `Git.Commit` (struct)
- `Git.Commit.Author` (struct)
- `Git.Credential` (struct)
- `Git.Credential.Attribute` (struct)
- `Git.Credential.Attribute.Key` (struct)
- `Git.Credential.Attributes` (struct)
- `Git.Credential.Attributes.Error` (enum)
- `Git.Credential.Operation` (enum)
- `Git.Merge` (enum)
- `Git.Merge.Mode` (enum)
- `Git.Object` (enum)
- `Git.Object.ID` (struct)
- `Git.Object.ID.Error` (enum)
- `Git.Path` (struct)
- `Git.Path.Error` (enum)
- `Git.Ref` (enum)
- `Git.Ref.Advertisement` (struct)
- `Git.Ref.Advertisement.Error` (enum)
- `Git.Ref.Name` (struct)
- `Git.Ref.Name.Error` (enum)
- `Git.Remote` (enum)
- `Git.Remote.Location` (struct)
- `Git.Remote.Location.Error` (enum)
- `Git.Status` (enum)
- `Git.Status.Code` (enum)
- `Git.Status.Entry` (struct)
- `Git.Status.Error` (enum)

### Git_Client

- `Git.Client` (struct)
- `Git.Client.Checkout` (enum)
- `Git.Client.Error` (enum)
- `Git.Client.Worktree` (enum)

### Git_Command

- `Git.Command` (struct)
- `Git.Command.Effect` (enum)
- `Git.Command.Source` (enum)
- `Git.Pathspec` (struct)
- `Git.Revision` (struct)

### Git_Hosting

- `Git.Hosting` (struct)
- `Git.Hosting.Failure` (enum)
- `Git.Hosting.Interface` (protocol)
- `Git.Hosting.Owner` (struct)
- `Git.Repository` (struct)

## Operations

### `Git.Hosting`

- `repositories(of:)`
- `commits(in:since:limit:)`
