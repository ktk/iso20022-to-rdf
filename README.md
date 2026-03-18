# ISO 20022 camt.053 → RDF

Converts ISO 20022 camt.053 bank statement XML files into RDF using [konstrukt](https://github.com/zazuko/konstrukt).

Tested with camt.053.001.04 account statements from PostFinance Switzerland.

The reason this exists: needing to query personal payment history and finding no useful open source tooling. Once it's RDF, querying is trivial.

## Pipeline

```
Load XML
    ↓
SPARQL CONSTRUCT → clean ISO 20022 RDF  →  output/camt.nt
    ↓
SPARQL CONSTRUCT → OLAP cube observations  →  output/cube.nt
```

**Stage 2** (`queries/01-camt-to-rdf/`) produces named RDF nodes for Statements, Entries, and Balances with all key fields from the camt.053 structure.

**Stage 3** (`queries/02-rdf-to-cube/`) derives one `cube:Observation` per entry using the [cube.link](https://cube.link/) vocabulary, suited for aggregation and analytics.

## Usage

```bash
# Default: loads from input/
./run.sh

# Custom input directory
./run.sh /path/to/statements/
```

## Querying

Load `output/camt.nt` and/or `output/cube.nt` into any SPARQL endpoint. A [QLever](https://github.com/ad-freiburg/qlever) setup is included in `qlever/`:

```bash
cd qlever
qlever index --overwrite-existing
qlever start
```

Sample queries and an interactive notebook are in [`docs/QUERIES.sparqlbook`](docs/QUERIES.sparqlbook) — open with the [SPARQL Notebook](https://marketplace.visualstudio.com/items?itemName=zazuko.sparql-notebook) VS Code extension. The raw `.rq` files are in [`docs/sparql/`](docs/sparql/).

Run the smoke test to verify all queries return results:

```bash
./smoke-test.sh
```

## Data model

| Prefix | Namespace |
|---|---|
| `iso20022:` | `http://example.org/iso20022#` |
| `cube:` | `https://cube.link/` |
| `dim:` | `https://example.org/dimension/` |

| Resource | IRI |
|---|---|
| Statement | `http://example.org/statement/{stmtId}` |
| Entry | `http://example.org/entry/{acctSvcrRef}` |
| Balance | `http://example.org/balance/{stmtId}/{balType}` |
| Observation | `https://example.org/observation/{acctSvcrRef}` |

## Requirements

- [konstrukt](https://github.com/zazuko/konstrukt) in `$PATH`
- `envsubst` (standard on macOS/Linux)

## Schema reference

Schema files available from the official ISO 20022 message definitions catalogue at https://www.iso20022.org/iso-20022-message-definitions. The input files use camt.053.001.04.
