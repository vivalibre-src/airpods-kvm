# Security

Use the repository’s private vulnerability reporting channel when available. If it is unavailable, ask the maintainer for a private channel without posting details in a public issue. Do not include device addresses or raw logs in public reports.

The USB accessory triggers a local request. Vendor and product IDs do not authenticate a physical device. Use trusted hardware, avoid duplicate markers, and pause automation when the accessory path is outside your control.

Review installers before running them. Use a private, user-owned checkout and keep it outside synchronized folders. Do not grant write access to other accounts. Local build receipts can detect changes but cannot establish publisher identity or protect against another program running as you. Recheck the source when updating.

Maintainers should restrict write access, require pull-request review and passing checks, block force pushes, enable secret scanning and private reports where available, and review release contents before tagging. Keep Actions tokens read-only for tests. See [GitHub branch protection](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches) and [Actions security](https://docs.github.com/en/actions/reference/security/secure-use).
