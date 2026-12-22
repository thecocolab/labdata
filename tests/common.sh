# Functions shared by the tests.

pass() {
  echo "PASS $1"
}

fail() {
  echo "FAIL $1"
}

accepts() { # NAME COMMAND...
  local name=$1
  local output
  shift
  if output=$("$@" 2>&1 < /dev/null); then
    pass "$name"
  else
    fail "$name: $(tail -n3 <<< "$output")"
  fi
}

refuses() { # NAME EXPECTED_MESSAGE COMMAND...
  local name=$1
  local expected=$2
  local output
  shift 2
  if output=$("$@" 2>&1 < /dev/null); then
    fail "$name: accepted"
  elif [[ $output == *"$expected"* ]]; then
    pass "$name"
  else
    fail "$name: another message: $(tail -n1 <<< "$output")"
  fi
}

same_content() { # NAME FOLDER FOLDER
  if diff -r --no-dereference "$2" "$3" \
    && [ "$(find "$2" | wc -l)" = "$(find "$3" | wc -l)" ]; then
    pass "$1"
  else
    fail "$1"
  fi
}
