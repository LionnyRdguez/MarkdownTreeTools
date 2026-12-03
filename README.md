# MarkdownTreeTools

![MarkdownTreeTools — tools for preparing Markdown context for AI](assets/MarkdownTreeTools-Social-Preview-1280x640.jpg)

**MarkdownTreeTools is a collection of command-line tools for preparing documents and Markdown files as context for artificial intelligence (AI) assistants.**

Its goal is to make it easier to turn information scattered across documents and folders into structured Markdown that can be supplied to an AI assistant as context. The generated files are primarily intended for this purpose rather than as polished, human-oriented documents. They remain readable, but the priority is to preserve the source content and make it easier to provide to an AI system.

## Why Markdown for AI context?

AI models can process many kinds of text and documents; Markdown is a practical format for AI workflows: it is plain text, widely used in technical documentation and code repositories, and represents structure through headings, lists, links, and code blocks.

Compared with a PDF, a clean Markdown version can make the text and its structure more direct to process. PDFs may require additional text extraction or layout interpretation, especially when they contain complex formatting or scanned pages. A Markdown version can therefore reduce unnecessary formatting noise and may use tokens more efficiently in some workflows. **The actual token count and savings depend on the document, the model, and the AI platform.**

Another practical problem appears when an AI interface limits how many files can be attached to a conversation. For example, when working with ChatGPT or another assistant, providing many separate notes and documents may be inconvenient or exceed an attachment limit. Combining existing Markdown files into one document can reduce the number of attachments needed. It does not bypass file-size limits or the model's context limit, but it provides a simpler way to supply a collection of related material.

## Available tools

MarkdownTreeTools currently includes two independent Zsh tools. They can be used separately or together, depending on the material you want to prepare.

### MarkitdownRecursive

**MarkitdownRecursive** converts supported documents inside a directory into individual Markdown files. It can process subdirectories recursively and preserves the source folder structure in the generated output, making it useful for converting a collection of documents into Markdown while keeping files organized.

Use it when your source material includes documents such as PDFs, Word files, PowerPoint presentations, spreadsheets, or other formats supported by MarkItDown.

**User manuals:** [English](Zsh/MarkitdownRecursive/User_Manual.md) · [Español](Zsh/MarkitdownRecursive/Manual_de_usuario.md)

**Download:** [MarkitdownRecursive.zsh](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh)

### Markdown Merger

**Markdown Merger** collects existing `.md` and `.markdown` files from a directory and combines their content into a single Markdown document. It supports both direct-folder and recursive collection, and adds file boundaries and source metadata so the combined document retains information about where each section came from.

Use it when you already have Markdown notes, converted documents, documentation, or research files that you want to provide to an AI assistant as one consolidated context document.

**User manuals:** [English](Zsh/MarkdownMerger/User_Manual.md) · [Español](Zsh/MarkdownMerger/Manual_de_usuario.md)

**Download:** [MarkdownMerger.zsh](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)

## A typical workflow

The tools can complement each other:

1. **Convert source documents:** use MarkitdownRecursive when your material contains formats that are not already Markdown.
2. **Consolidate Markdown files:** use Markdown Merger when you want to combine multiple Markdown files into one document.
3. **Provide the result as AI context:** attach or paste the generated Markdown document into your AI assistant, subject to that platform's file-size and context limits.

You do not need to use both tools. If your files are already Markdown, you can use Markdown Merger directly. If you want individual Markdown files that retain their folder structure, MarkitdownRecursive may be all you need.

## Download the latest release

The latest release provides each tool as an individual script:

- [Download MarkitdownRecursive.zsh](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh)
- [Download MarkdownMerger.zsh](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)

See [All releases](https://github.com/LionnyRdguez/MarkdownTreeTools/releases) for version history and release notes. Each tool has its own requirements, installation instructions, command-line options, examples, and troubleshooting guidance in its user manuals.

## Repository structure

```text
MarkdownTreeTools/
├── assets/
│   ├── Icon_MarkdownTreeTools.png
│   └── MarkdownTreeTools-Social-Preview-1280x640.jpg
└── Zsh/
    ├── MarkitdownRecursive/
    │   ├── MarkitdownRecursive.zsh
    │   ├── User_Manual.md
    │   ├── Manual_de_usuario.md
    │   └── tests/
    └── MarkdownMerger/
        ├── MarkdownMerger.zsh
        ├── User_Manual.md
        ├── Manual_de_usuario.md
        └── tests/
```

## Documentation and future tools

Each tool has a dedicated directory under `Zsh/`, containing its script, tests, and user documentation in English and Spanish. This keeps each tool independent and makes the project easier to extend.

As new tools are added, they will be introduced in the **Available tools** section using the same pattern: a short explanation of what the tool does, its intended use, links to both language versions of its user manual, and a direct download link when the tool is included in a release.

For installation requirements and step-by-step usage instructions, open the user manual for the tool you intend to use.
