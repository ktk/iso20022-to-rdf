#!/bin/bash

# Configuration
#INPUT_DIR="/Users/ktk/workspace/private/iso20022-to-rdf/input"
INPUT_DIR="/Users/ktk/data/Privat/Yellownet XML"
SPARQL_ENDPOINT="http://localhost:3000/sparql.anything"
OUTPUT_DIR="target/xml" # Output files in the same directory

# Iterate through all XML files in the input directory
for xml_file in "$INPUT_DIR"/*.xml; do
  # Get the base filename without extension
  base_name=$(basename "$xml_file" .xml)
  
  # Define the output file name
  output_file="$OUTPUT_DIR/$base_name.nt"
  
  # Create the SPARQL query dynamically
  sparql_query=$(cat <<EOF
PREFIX fx: <http://sparql.xyz/facade-x/ns/>
PREFIX schema: <http://schema.org/>
PREFIX xyz: <http://sparql.xyz/facade-x/data/>
PREFIX rdf: <http://www.w3.org/1999/02/22-rdf-syntax-ns#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX myns: <http://example.org/myns/>

CONSTRUCT {
   ?s ?p ?o .
} WHERE {
     SERVICE<x-sparql-anything:>{
        fx:properties fx:location "$xml_file";  
                      fx:media-type "application/xml".  
        ?s ?p ?o .
    }
}
EOF
  )

  # Perform the query and save the output
  curl -X POST \
       -H "Accept: application/n-triples" \
       --data-urlencode "query=$sparql_query" \
       "$SPARQL_ENDPOINT" \
       -o "$output_file"

  # Print status
  if [[ $? -eq 0 ]]; then
    echo "Processed: $xml_file -> $output_file"
  else
    echo "Error processing: $xml_file"
  fi
done
