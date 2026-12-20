# NAIJA PLAY question-bank expansion ledger

The ledger tracks drafted additions, while the reconciled count report tracks distinct prompt text across the local solo-game bank and all JSONL batches.

| Collection | Draft records | Status |
|---|---:|---|
| Existing integrated bank (Build 012 baseline) | 394 | Existing project content; review status varies |
| Batch 001 | 50 | Drafts; needs review |
| Batch 002 | 50 | Drafts; needs review |
| Batch 003 | 82 | Drafts; needs review |
| Batch 004 | 93 | Drafts; needs review |
| Batch 005 | 100 | Drafts; needs review |
| Batch 006 | 105 | Drafts; needs review |
| Batch 007 | 126 | Drafts; needs review |
| Batch 008 | 50 | Drafts; needs review |
| Batch 009 | 88 | Drafts; needs review |
| Batch 010 | 100 | Drafts; needs review |
| Batch 011 | 100 | Drafts; needs review |
| Batch 012 | 35 | Drafts; needs review |
| Batch 013 | 127 | Drafts; needs review |
| Batch 014 | 47 | Drafts; needs review |
| Batch 015 | 48 | Drafts; needs review |
| Batch 016 | 46 | Drafts; needs review |
| Batch 017 | 100 | Drafts; needs review |
| Batch 018 | 150 | Drafts; needs review |
| **Batch 019** | **45** | **Drafts; needs review** |

## Build 031 reconciliation

- Local solo-game bank: 345 rows.
- JSONL records: 1,542; unique normalized prompts: 1,530.
- Exact-normalized overlap between local bank and JSONL: 37.
- **Distinct prompt total across both sources: 1,838.**
- Batch 019 adds 45 prompts not found by exact-normalized comparison in the local bank or earlier JSONL batches.
- The prior Build 030 count report stated 1,770; a fresh calculation against its actual files yields 1,793. Build 031 corrects this count.

All expansion batches remain editorial drafts unless explicitly marked otherwise. Structural checks (four distinct options, correct answer included, explanation present, exact-prompt duplicate screening) do not establish factual accuracy. Batch 019 has no source URLs yet and must be fact-checked before publication. No live Supabase query or import was performed for this build.

## Batch 020 — Build 032
- Added 27 structurally valid new question drafts.
- Categories: geography, history, civics, culture, food, literature, sports, science, business.
- Review status: `needs_review`; source URLs require editorial verification.

## Batch 021 — Build 033
- Added: 96 new draft prompts.
- Topics: geography, history, culture, food, music, film, sports, literature, science, economy and languages.
- Status: `needs_review`; source verification required.

## Batch 021 — Build 033
- Added: 98 draft records; 96 net-new distinct prompts after exact matching against prior JSONL and local bank.
- Topics: geography, history, culture, food, music, film, sports, literature, science, economy, national symbols and languages.
- Status: `needs_review`; source verification required.


## Batch 022 — Build 034
- Added: 51 source-linked question drafts.
- Topics: national parks, conservation geography, Osun-Osogbo heritage, Nigerian football records and Wole Soyinka.
- Exact prompt overlaps against prior JSONL and extracted local-bank prompts: 0.
- Status: `needs_review`; source-backed but editorial fact-check and semantic duplicate review remain required.
- No live Supabase import or query was performed.


## Batch 023 — Build 035
- Added: 51 source-linked draft questions.
- Topics: national geography, rivers, borders, civic identifiers, government structure, colonial history, census history, cultural heritage and creative industries.
- Exact-normalized overlap against all previous packaged JSONL prompts and local solo-game bank: 0.
- Review status: `needs_review`; source-backed drafts still require editorial fact-checking and semantic duplicate review.
- Recalculated prior distinct count: 2050; updated packaged distinct count: 2101.
- No live Supabase import or query was performed.


## Batch 024 — Build 036
- Added: 41 source-linked draft questions.
- Topics: Nigerian space and satellite services, meteorology, petroleum-sector history and regulation, university history, and archaeological/cultural heritage.
- Exact-normalized overlap against packaged JSONL prompts and extracted local solo-game prompts: 0.
- Review status: `needs_review`; source-backed drafts still require editorial fact-checking and semantic duplicate review.
- Updated packaged distinct draft-prompt count: 2142.
- No live Supabase import or query was performed.


## Batch 025 — Build 037
- Added: 41 source-linked draft questions.
- Topics: Nigerian film institutions and audiovisual archives, National Archives, museums and monuments, Esie heritage, National Theatre and FESTAC ’77, and census history.
- Exact-normalized overlap against packaged JSONL prompts and extracted local solo-game prompts: 1.
- Review status: `needs_review`; source-linked drafts still require editorial fact-checking and semantic duplicate review.
- Updated packaged distinct draft-prompt count: 2183.
- No live Supabase import or query was performed.


## Batch 026 — Build 038
- Added: 37 source-linked draft questions.
- Topics: Nigerian federal structure and geopolitical zones, borders, rivers, highlands, vegetation, and major cities.
- Exact-normalized overlaps excluded against packaged JSONL and extracted local-bank prompts: 5.
- Review status: `needs_review`; source-linked drafts require editorial fact-checking and semantic duplicate review.
- Updated packaged distinct draft-prompt count: 2220.
- No live Supabase import or query was performed.


## Batch 027 — Build 039
- Added: 117 source-linked draft questions (minimum 100-question set requirement met).
- Topics: Nigerian geography, civics, history, culture, education and heritage.
- Exact-normalized overlap against packaged JSONL and extracted local solo-game prompts: 14.
- Review status: `needs_review`; source-linked drafts still require editorial fact-checking and semantic duplicate review.
- Updated packaged distinct draft-prompt count: 2337.
- No live Supabase import or query was performed.


## Batch 028 — Build 040
- Added: 103 source-linked draft questions (minimum 100-question set requirement met).
- Topics: state capitals, national parks and conservation, national symbols, Nigerian history, and federal government structure.
- Exact-normalized overlaps excluded against packaged JSONL and extracted local-bank prompts: 15.
- Review status: `needs_review`; semantic duplicate review and editorial fact-checking remain required.
- Updated packaged distinct draft-prompt count: 2440.
- No live Supabase import or query was performed.


## Batch 029 — Build 041
- Added: 116 source-linked draft questions (minimum 100-question set requirement met).
- Topics: geography, national profile, civic structure, Nigerian history, identity management, petroleum institutions, education, culture, tourism and economy.
- Exact-normalized overlaps excluded: 13.
- Status: `needs_review`; source-linked drafts still require editorial fact-checking and semantic duplicate review.
- Updated packaged distinct draft-prompt count: 2556.
- No live Supabase import or query was performed.


## Batch 030 — Build 042
- Added: 120 source-linked draft questions (minimum 100-question set requirement met).
- Topics: Nigerian national parks, conservation administration, National Theatre, university histories, census history, arts and crafts, country profile, geography and education structure.
- Exact-normalized overlaps excluded against packaged JSONL/local prompt strings: 14.
- Review status: `needs_review`; source-linked drafts require editorial fact-checking and semantic duplicate review.
- Updated packaged distinct draft-prompt count: 2676.
- No live Supabase import or query was performed.


## Batch 031 — Build 043
- Added: 106 source-linked draft questions.
- Topics: Nigerian geography and national profile, pre-colonial and colonial history, cultural heritage, census history, national statistics, government and economic sectors.
- Exact-normalized overlaps excluded against prior JSONL/local prompt strings: 9.
- Status: `needs_review`; editorial fact-checking and semantic duplicate review remain required.
- Reconciled packaged distinct draft-prompt total: 2676 + 106 = 2782.
- No live Supabase query or import was performed.


## Batch 032 — Build 044
- Added: 118 source-linked draft questions (minimum 100-question set requirement met).
- Topics: national symbols, Nigerian geography and country profile, historical kingdoms and state formation, the 1914 amalgamation, independence, and the National Archives.
- Exact-normalized overlaps excluded against prior packaged JSONL/local prompt strings: 19; internal candidate duplicates removed: 0.
- Review status: `needs_review`; editorial fact-checking and semantic duplicate review remain required.
- Updated packaged distinct draft-prompt count: 2900.
- No live Supabase import or query was performed.


## Batch 033 — Build 045
- Added: 115 source-linked draft questions (minimum 100-question set requirement met).
- Topics: Nigerian space science and satellite missions, Olympic history and sports administration, digital policy and IT development, and Nigerian university history.
- Exact-normalized overlaps excluded against prior packaged JSONL/local prompt strings: 7.
- Review status: `needs_review`; editorial fact-checking and semantic duplicate review remain required.
- Updated packaged distinct draft-prompt count: 3015.
- No live Supabase import or query was performed.
