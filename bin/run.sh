#!/usr/bin/env bash

# Synopsis:
# Run the test runner on a solution.

# Arguments:
# $1: exercise slug
# $2: absolute path to solution folder
# $3: absolute path to output directory

# Output:
# Writes the test results to a results.json file in the passed-in output directory.
# The test results are formatted according to the specifications at https://github.com/exercism/docs/blob/main/building/tooling/test-runners/interface.md

# Example:
# ./bin/run.sh two-fer /absolute/path/to/two-fer/solution/folder/ /absolute/path/to/output/directory/

set -eo pipefail

# If any required arguments is missing, print the usage and exit
if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ]; then
    echo "usage: ./bin/run.sh exercise-slug /absolute/path/to/two-fer/solution/folder/ /absolute/path/to/output/directory/"
    exit 1
fi

slug="$1"
input_dir="${2%/}"
output_dir="${3%/}"
root_dir=$(realpath $(dirname "$0")/..)
results_file="${output_dir}/results.json"

# Create the output directory if it doesn't exist
mkdir -p "${output_dir}"

echo "${slug}: testing..."

run_dir=$(mktemp -d)
trap 'rm -rf -- "${run_dir}"' EXIT
project_dir="${run_dir}/solution"
report_file="${run_dir}/report.json"
temp_results_file="${run_dir}/results.json"
build_log="${run_dir}/build.log"
sanitized_log="${run_dir}/sanitized.log"
mkdir -p "${project_dir}"

# Copy the submission and cached dependencies into the project directory
cp -a -- "${input_dir}/." "${project_dir}/"
chmod u+w -- "${project_dir}"
cp -R "${root_dir}/_build" "${project_dir}/"

# Add the listener options to the staged Rebar config
cat "${root_dir}/bootstrap/eunit.config" >> "${project_dir}/rebar.config"

# Run the tests for the provided implementation file and redirect stdout and
# stderr to capture it
EXERCISM_RESULTS="${report_file}" \
EXERCISM_WORK_DIR="${run_dir}" \
ERL_AFLAGS="-pa \"${root_dir}/runner\" -pa \"${root_dir}/_build/default/lib/lfe/ebin\" -s exercism_test_source unskip ${ERL_AFLAGS:-}" \
make -C "${project_dir}" -s test > "${build_log}" 2>&1 || :

if [ -s "${report_file}" ]; then
    jq '(.message, .tests[]?.message | strings) |= trim' "${report_file}" > "${temp_results_file}"
else
    # Sanitize the output
    sed -E \
        -e '/^===> File Errors:/,/^[^[:blank:]]/ { /^===>/d; /^[[:blank:]]/d; }' \
        -e '1,2d' \
        -e '/^(===>| ~~>)/d' \
        -e '/^[[:blank:]]*$/d' \
        -e "s~${project_dir}~<solution-dir>~g" \
        -e "s~${input_dir}~<solution-dir>~g" "${build_log}" > "${sanitized_log}"
    if [ ! -s "${sanitized_log}" ]; then
        jq -n '{message: "No EUnit results were produced.", status: "error", tests: [], features: {tests: ["results_per_test", "task_ids"]}}' > "${temp_results_file}"
    else
        jq --sort-keys -Rs '
            ltrim | .[:10000] | rtrim |
            {features: {tests: ["results_per_test", "task_ids"]}, status: "error", message: ., tests: []}
        ' "${sanitized_log}" > "${temp_results_file}"
    fi
fi

mv "${temp_results_file}" "${results_file}"

echo "${slug}: done"
