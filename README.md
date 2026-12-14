# MarkdownTreeTools

![MarkdownTreeTools — tools for preparing Markdown context for AI](assets/MarkdownTreeTools-Social-Preview-1280x640.jpg)

**MarkdownTreeTools is a collection of command-line tools designed to prepare documents and Markdown files as context for artificial intelligence (AI) assistants.**

> 🎯 **Main goal:** Make it easier to convert information scattered across different documents and folders into a **structured Markdown** format that is ready to be provided to an AI assistant.
>
> The generated files are intended primarily as context for AI models rather than as polished documents for human reading: *they remain readable, but the priority is to preserve the original content and make it easy to provide that content to an AI tool.*

## Available tools

<h3><img src="assets/Icon_MarkitdownRecursive.png" alt="" width="70" height="70" align="middle" /> MarkitdownRecursive</h3>

**MarkitdownRecursive** converts supported documents within a directory into individual Markdown files. It can process subdirectories recursively and preserves the original folder structure in the generated output. This makes it useful for converting a collection of documents to Markdown while keeping the files organized.

Use it when your source material includes documents such as PDF files, Word documents, PowerPoint presentations, spreadsheets, or other formats supported by MarkItDown.

#### Installation and workflow

##### I want to use it on Windows with PowerShell

**User manuals:** [English](Powershell/MarkitdownRecursive/User_Manual_MarkitdownRecursive_PowerShell.md) · [Español](Powershell/MarkitdownRecursive/Manual_de_Usuario_MarkitdownRecursive_PowerShell.md)  
**Download:** [MarkitdownRecursive.ps1](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.ps1)

##### I want to use it on Linux or macOS with Zsh

**User manuals:** [English](Zsh/MarkitdownRecursive/User_Manual_MarkitdownRecursive_Zsh.md) · [Español](Zsh/MarkitdownRecursive/Manual_de_Usuario_MarkitdownRecursive_Zsh.md)  
**Download:** [MarkitdownRecursive.zsh](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkitdownRecursive.zsh)

---

<h3><img src="assets/Icon_MarkdownMerger.png" alt="" width="70" height="70" align="middle" /> MarkdownMerger</h3>

**MarkdownMerger** collects existing `.md` and `.markdown` files from a directory and combines their contents into a single Markdown document. It supports both non-recursive collection from a single folder and recursive collection, which automatically traverses all subdirectories and gathers the documents found in them. It also adds file delimiters and source metadata so that the combined document retains information about where each section came from.

Use it when you already have Markdown notes, converted documents, documentation, or research files that you want to provide to an AI assistant as a single, consolidated context document.

#### Installation and workflow

##### I want to use it on Windows with PowerShell

**User manuals:** [English](Powershell/MarkdownMerger/User_Manual_MarkdownMerger_PowerShell.md) · [Español](Powershell/MarkdownMerger/Manual_de_Usuario_MarkdownMerger_PowerShell.md)  
**Download:** [MarkdownMerger.ps1](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.ps1)

##### I want to use it on Linux or macOS with Zsh

**User manuals:** [English](Zsh/MarkdownMerger/User_Manual_MarkdownMerger_Zsh.md) · [Español](Zsh/MarkdownMerger/Manual_de_Usuario_MarkdownMerger_Zsh.md)  
**Download:** [MarkdownMerger.zsh](https://github.com/LionnyRdguez/MarkdownTreeTools/releases/latest/download/MarkdownMerger.zsh)

## Why use Markdown as context for AI?

AI models can process many types of text and documents. Markdown is a practical format for AI workflows: it is plain text, widely used in technical documentation and code repositories, and represents structure through headings, lists, links, and code blocks.

Compared with a PDF file, a clean Markdown version allows text and structure to be processed more directly. PDFs and other file types may require additional text extraction or layout interpretation, especially when they contain complex formatting. As a result, a Markdown version can reduce unnecessary formatting noise and use tokens more efficiently in some workflows.

Another practical issue arises when an AI interface limits the number of files that can be attached to a conversation. For example, when working with ChatGPT or another assistant, providing many notes and documents separately can be inconvenient or exceed the attachment limit. Combining existing Markdown files into a single document reduces the number of attachments needed. Although this does not eliminate file-size limits or the model's context limit, it provides a much simpler way to supply a collection of related material.

## Documentation and future tools

Each tool has its own directory containing its script, tests, and user documentation in English and Spanish. This keeps each tool independent and makes the project easier to expand.

As new tools are added, they will be presented in the **Available tools** section using the same format: a brief explanation of what the tool does, its intended use, and an **Installation and workflow** section organized by platform, including links to its user manuals and direct downloads.

For installation requirements and step-by-step usage instructions, open the user manual for the tool you want to use.
