# ISO 20022 camt.053 → RDF

Converts ISO 20022 camt.053 bank statement XML files into RDF using [konstrukt](https://github.com/zazuko/konstrukt) — a Rust pipeline that triplifies XML via the [Facade-X](https://github.com/SPARQL-Anything/sparql.anything) model and transforms the result with SPARQL CONSTRUCT queries.

Tested with camt.053.001.04 account statements from PostFinance Switzerland.

The reason this exists: needing to query personal payment history and finding no useful open source tooling. Once it's RDF, querying is trivial.

## Pipeline

The pipeline runs in three stages:

```
Load XML → Facade-X RDF (1:1)
    ↓
SPARQL CONSTRUCT → clean ISO 20022 RDF graph
    ↓
SPARQL CONSTRUCT → OLAP cube:Observation triples
    ↓
Dump output/result.nt
```

### Stage 1 — Load (Facade-X)

All XML files are loaded as-is into RDF using the Facade-X model. Every XML element becomes a blank node typed as `xyz:ElementName`, child elements are linked via `rdf:_1`, `rdf:_2`, …, text content is `rdf:_1 "text"`, and XML attributes become `xyz:AttrName "value"`. This is a lossless, structural 1:1 representation.

### Stage 2 — Clean ISO 20022 RDF (`queries/01-camt-to-rdf/`)

Transforms the Facade-X representation into a proper RDF graph with named IRIs and meaningful properties, borrowing ISO 20022 semantics.

| Query | Maps |
|---|---|
| `01-statement.sparql` | `Stmt` → `iso20022:Statement` with IBAN, owner, message ID, creation datetime, provenance |
| `02-entry.sparql` | `Ntry` → `iso20022:Entry` with all fields, linked to parent Statement |
| `03-balance.sparql` | `Bal` → `iso20022:Balance` (opening/closing), linked to Statement |

**Entry fields extracted:**

| XML path | RDF property | Type |
|---|---|---|
| `Ntry/AcctSvcrRef` | `iso20022:acctSvcrRef` | IRI basis |
| `Ntry/Amt` + `@Ccy` | `iso20022:amount` + `iso20022:currency` | `xsd:decimal` |
| `Ntry/CdtDbtInd` | `iso20022:creditDebitIndicator` | `CRDT` / `DBIT` |
| `Ntry/Sts` | `iso20022:status` | e.g. `BOOK` |
| `Ntry/BookgDt/Dt` | `iso20022:bookingDate` | `xsd:date` |
| `Ntry/ValDt/Dt` | `iso20022:valueDate` | `xsd:date` |
| `Ntry/RvslInd` | `iso20022:reversal` | `xsd:boolean` |
| `Ntry/BkTxCd/Domn/Cd` | `iso20022:txCodeDomain` | e.g. `PMNT` |
| `Ntry/BkTxCd/Domn/Fmly/Cd` | `iso20022:txCodeFamily` | e.g. `ICDT` |
| `Ntry/BkTxCd/Domn/Fmly/SubFmlyCd` | `iso20022:txCodeSubFamily` | e.g. `AUTT` |
| `Ntry/AddtlNtryInf` | `iso20022:additionalInfo` | free text |

### Stage 3 — OLAP Cube (`queries/02-rdf-to-cube/`)

Derives one `cube:Observation` per entry from the clean ISO 20022 model, using the [cube.link](https://cube.link/) vocabulary. Each observation carries all dimensions as flat properties for easy aggregation and querying.

## Usage

```bash
# Default: loads from input/
./run.sh

# Custom input directory
./run.sh /path/to/statements/
```

Output is written to `output/result.nt`.

To inspect intermediate stages, uncomment `intermediate_dump_dir` in `pipeline.yaml`.

## Querying

Once you have `output/result.nt`, query it with any SPARQL tool. Example using ARQ:

```bash
sparql --results=csv --data=output/result.nt --query=sparql/myquery.rq
```

Example query — all debit transactions containing "Transferwise":

```sparql
PREFIX dim: <https://example.org/dimension/>

SELECT ?date ?amount ?currency ?info {
  ?obs dim:creditDebitIndicator "DBIT" ;
       dim:bookingDate ?date ;
       dim:amount ?amount ;
       dim:currency ?currency ;
       dim:additionalInfo ?info .
  FILTER(CONTAINS(?info, "Transferwise"))
} ORDER BY ?date
```

## Data model

Prefixes used:

| Prefix | Namespace |
|---|---|
| `iso20022:` | `http://example.org/iso20022#` |
| `cube:` | `https://cube.link/` |
| `dim:` | `https://example.org/dimension/` |
| `xyz:` | `http://sparql.xyz/facade-x/data/` (Facade-X, Stage 1 only) |

IRI patterns:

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

The `docs/` directory contains the full ISO 20022 Cash Management XSD archive including `camt.053.001.13.xsd`. Schema files were obtained from the official ISO 20022 message definitions catalogue at https://www.iso20022.org/iso-20022-message-definitions.

The input files use camt.053.001.04; the structure is compatible, but note that in v13 `AcctSvcrRef` and `BookgDt` on `Ntry` are optional.
