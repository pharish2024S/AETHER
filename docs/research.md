# ATLAS science library

Retrieval-augmented generation (RAG) lets ATLAS look up a few relevant passages before asking a local model to explain them. This feature uses the JPL observatory chat. The position solver, eclipse scout and navigation tools continue to use their own data.

## Built-in science notes

[The library](../assets/nasa/knowledge.json) contains 38 short, manually written summaries of NASA Science pages. Each record has a stable ID, topic, search keywords and source path relative to https://science.nasa.gov/. The headings are AETHER topic labels. This is a static collection. It does not update with the simulation clock or fetch live science news. The links identify retrieved sources. A model can still misrepresent them.

| Input | Behavior |
|---|---|
| Why is Io so volcanic? | Searches notes about Io |
| Why is it red? | Uses the selected target as context |
| Research why the Moon has phases | Searches notes even if a tool would normally answer |
| Why does the Moon have phases? | Uses the existing measurement tool |
| Research what is the GDP of Mars? | Reports a missing match |
| Ask what a pulsar is | Requests unsourced conversation when Local AI is on |

## How the built-in notes are ranked

1. ATLAS builds a small word index once, in memory. Body names narrow the candidates. A name alone is insufficient. Words are matched after case folding and basic plural normalization.
2. BM25 rewards distinctive matching terms and adjusts for different note lengths. This works with AI off. In that mode the app makes no Ollama requests.
3. With Local AI enabled, ATLAS also tries the loopback Ollama embedding endpoint. It compares a 384-dimensional MiniLM query vector with the saved, normalized vectors by cosine similarity. This supports paraphrases that share no keywords. The hybrid score adds six times cosine similarity to BM25. A semantic-only candidate needs cosine similarity of at least 0.60. These are tunable heuristics. The score is not a probability.
4. At most two passages qualify. A second passage must score at least 82% of the first. Missing, invalid or stale vectors leave keyword ranking available. If no passage qualifies, generation is skipped.
5. When available, Qwen3 receives the question and those passages without chat history. It is asked to acknowledge missing evidence. A conservative check rejects new numeric tokens and sentences with little vocabulary overlap. This catches some unsupported additions but cannot verify meaning. The app constructs links from local record IDs. Model text cannot create clickable links, set a destination or start a plan. Close chat, send a new question or cancel to discard an in-progress request.

If the summarizer fails, ATLAS shows saved text. **Read note** adds the original local summary to chat. A manual click on a NASA title opens the web page. All inference happens through 127.0.0.1 on the same machine. AI defaults to off. There is no background indexing during flight.

## NASA Science archive

If there is no valid local import, AETHER loads 29 offline summaries based on 23 NASA Science pages alongside its 38 built-in notes. These short paraphrases include search vectors. A successful full import replaces the starter pack at the next launch. Type **library** in ATLAS to see which archive is active.

If Python rejects the NASA certificate on Windows, the importer retries with the system copy of curl and keeps HTTPS certificate verification enabled. If verification still fails, the importer stops and keeps your existing library. Check the printed UTC time against your system clock. In Windows Settings, open **Time & language → Date & time**, enable automatic time and select **Sync now**. Retry on a trusted connection. If the certificate has expired, wait for renewal. You can keep exploring offline.

Run `python tools/atlas_import.py` from the project root. Python 3.10+ and the standard library are sufficient. This fetches public pages from [NASA Science](https://science.nasa.gov/). The importer sends page requests, never chat messages. It starts with reliable paths, discovers additional topic and mission URLs from NASA sitemaps and samples across subjects. The default checks up to 135 pages. Coverage is selective. It excludes most news and media. Space research can change and this library cannot answer every question.

- The importer keeps editorial paragraphs and section headings, filters navigation and duplicate text, and limits each page to 40 passages. The search snapshot contains at most 2,400 distinct passages. Its source paths, page dates and UTC check times stay attached to the text. Credit for imported article text belongs to NASA Science and the credited authors. Check individual rights and credits before redistributing a build containing a generated archive.
- `build/atlas/library.sqlite3` caches each successful page and stores normalized MiniLM vectors keyed by a digest of model, title and text. Failed page reads preserve older entries. A major loss of text blocks replacement. Conditional requests use available HTTP validators. The importer checks its temporary output before an atomic rename to `assets/nasa/atlas_library.dat`. Both files stay out of Git.
- The app verifies the archive checksum and record structure, then builds an in-memory word index at startup. A missing or invalid snapshot leaves the built-in notes available. Type **library** for status. Source dates describe the article or the last successful check. They are independent of JPL time.
- For questions about a particular body, ATLAS prefers a relevant built-in summary that matches at least half of the topic terms. Otherwise it searches the archive using BM25, section headings, phrase overlap and optional vector similarity. Up to two distinct headings can qualify. The second needs at least 87% of the first score. When the archive has no good match, ATLAS can still use the built-in notes. Keyword-only searches can miss paraphrases. Read the passages and check the sources before relying on a summary.
- The generated archive contains text and vectors only. ATLAS displays citations with local links and dates. The only web links in these results lead to NASA Science. Retrieved text cannot invoke simulation tools.

### Updating the archive

Run one importer at a time. Restart AETHER to load a new snapshot. None of these commands install a scheduled task.

| PowerShell command | Purpose |
|---|---|
| `python tools/atlas_import.py --watch` | Check daily until Ctrl+C, reusing pages less than seven days old |
| `python tools/atlas_import.py --days 0` | Recheck pages immediately |
| `python tools/atlas_import.py --limit 60 --no-embed` | Check up to 60 pages without generating new vectors |
| `python tools/atlas_import.py --offline` | Rebuild from cached page text, using local Ollama if available |
| `python tools/test_atlas_import.py` | Run importer tests with local fixtures |
| `godot --headless --script tools/evaluate_archive.gd` | Check 18 first-result topic titles after a real import, using the Godot 4.8 executable on your PATH |

Installation from the ZIP with `--refresh` seeds cached vectors for exactly matching text. To compute vectors for new text and for semantic queries, install `ollama pull all-minilm`. If the model is unavailable, keyword search still works. Local summaries require `qwen3:1.7b`. An interrupted import can be resumed by repeating the command. If the source website changes its markup, review skipped pages and the [extractor](../tools/atlas_import.py). The topic evaluation can flag changes in the source material and does not grade generated answers.

## Extend and verify the built-in notes

Edit the JSON notes, keep unique IDs and check the source for each claim. The built-in vector file is derived data. To regenerate it using Python 3 and local Ollama, run these commands in the project root.

```powershell
ollama pull all-minilm
python tools/build_knowledge.py
python tools/verify.py
```

The index includes a SHA-256 fingerprint of the notes with LF line endings. It stores rounded integer vectors using a scale of 10,000. Changing the embedding model requires updating both model constants, dimension checks and thresholds, then rebuilding. The bundled vectors are ready for use.

[Offline checks](../tests/knowledge.gd) include 20 example top-result questions and seven no-match prompts plus integration checks. These are regression fixtures, not independent estimates of real-world accuracy. With Ollama and qwen3:1.7b installed, run the optional [live checks](../tools/atlas_smoke.gd) as described in the README. For a new topic, test both a likely question and a question the source cannot answer.
