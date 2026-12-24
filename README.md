# git

Use this package when a Swift tool needs to drive the installed git on a local repository: clone, fetch, commit, check out, and read back state such as the current commit, ancestry, status and file list as typed values.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/git", branch: "main")`
- `.product(name: "Git", package: "git")`
- `.product(name: "Git Client", package: "git")`
- `.product(name: "Git Command", package: "git")`
- `.product(name: "Git Hosting", package: "git")`
- `.product(name: "Git Hosting Client", package: "git")`
- `.product(name: "Git JSON", package: "git")`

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
