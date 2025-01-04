#!/bin/bash

# Configuration
INPUT_DIR="target/xml"
OUTPUT_DIR="target/reason"
RULES_FILE="reason/Ntry.n3"
EYE_COMMAND="eye --nope --quiet --pass --pass-only-new"

# Ensure the output directory exists
mkdir -p "$OUTPUT_DIR"

# Substring filter (optional)
FILTER="${1:-}"

# Iterate through all *.nt files in the input directory
for nt_file in "$INPUT_DIR"/*.nt; do
  # Get the base name of the file (without directory and extension)
  base_name=$(basename "$nt_file" .nt)
  
  # Check if the file matches the optional filter
  if [[ -z "$FILTER" || "$nt_file" == *"$FILTER"* ]]; then
    # Define the output file name with .ttl extension in the output directory
    output_file="${OUTPUT_DIR}/${base_name}.ttl"
    
    # Run EYE reasoner
    $EYE_COMMAND --output "$output_file" "$nt_file" "$RULES_FILE"
    
    # Check the exit status and print status
    if [[ $? -eq 0 ]]; then
      echo "Processed: $nt_file -> $output_file"
    else
      echo "Error processing: $nt_file"
    fi
  else
    echo "Skipped: $nt_file (does not match filter)"
  fi
done
