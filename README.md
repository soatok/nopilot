# Nopilot: The missing opt-out for Copilot reviews

![Nopilot logo](.github/nopilot-logo.png)

Tired of the non-consensual "Copilot reviews" on pull requests, just because the submitter uses Copilot themselves?
Wish GitHub had a toggle that would block them entirely?

Well, this is the next best thing. **Nopilot** is a GitHub action that fails or automatically closes Pull Requests when
a Copilot code review was requested. 

## Installing

> [!NOTE]
> Use [zizmor](https://zizmor.sh/) to keep all your workflows up-to-date. 

Create a new action workflow (e.g., `.github/workflows/nopilot.yml`) or add it to your existing workflows.

Example workflow:

```yaml
on:
  pull_request_target:
    types: [opened, reopened, review_requested]

permissions:
  pull-requests: write # needed for close mode below

jobs:
  enforce:
    runs-on: ubuntu-latest
    steps:
      - uses: soatok/nopilot@v1
        # Note: use zizmor to replace this with the SHA256 commit hash of the latest release
        with:
          mode: close # fail
```

That's all there is to it.

## Q&A

### Does This Block AI Contributions?

No. This only fails or closes pull requests that come with a "Copilot code review". Since GitHub doesn't give users an
option to disable other people's code review requests, I took matters into my own paws.

### Can I reopen a pull request that Nopilot closed?

Yes. In `close` mode, Nopilot first posts a short comment explaining the close, carrying a hidden marker, and
will close a pull request at most **once**. The marker is how a later run tells a close by Nopilot apart from a
close by another workflow running under the same bot account. If it's a valuable contribution
in spite of the Copilot review annoyance, you're free to reopen it and keep reviewing it, even if someone requests
Copilot again.

### If you hate it so much, why don't you just leave GitHub?

If you can vote with your feet and move your software development to [Codeberg](http://codeberg.org/) or some other 
platform? Awesome. You should totally do that if you want to!

**But that's not an option for everyone.** Saying "Just \_\_\_" as if it's the only option on the table is kind of rude.
Instead, I built this to help people push back on Microslop's dark patterns.
