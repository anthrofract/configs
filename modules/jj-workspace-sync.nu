def 'main snapshot' [] {
  let roots = jj --ignore-working-copy workspace list -T 'if(root, json(root.absolute()) ++ "\n")' | from json --objects
  if ($roots | length) < 2 { return }

  for root in $roots {
    if ($root | path join .jj | path exists) {
      try {
        jj --quiet -R $root util snapshot
      } catch {|err| print -e $err.msg }
    }
  }
}

def repo-dir [root: path] {
  let repo = $root | path join .jj repo
  # Secondary workspaces store a path to the shared repo instead of a directory
  if ($repo | path type) == file {
    $repo | path dirname | path join (open --raw $repo | str trim) | path expand
  } else {
    $repo
  }
}

def register [root: path, trigger: record] {
  watchman watch $root | ignore
  [trigger $root $trigger] | to json -r | watchman -j | ignore
}

def main [] {
  const script = path self
  # Watchman rewrites state beside its socket when jj registers a new workspace
  let dir = watchman get-sockname | from json | get sockname | path dirname
  register $dir {
    name: jj-workspace-discovery
    command: [$script]
    expression: [name state]
  }

  let repos = watchman watch-list | from json | get roots | each {|root|
    try { repo-dir $root } catch {|err| print -e $"($root): ($err.msg)" }
  } | uniq

  # A watch can exist without its trigger. Watchman leaves identical registrations alone
  for repo in $repos {
    try {
      let heads = $repo | path join op_heads heads
      if ($heads | path exists) {
        register $heads {
          name: jj-workspace-sync
          command: [$script snapshot]
          chdir: '../../../..'
          expression: [match '[0-9a-f]*']
        }
      }
    } catch {|err| print -e $"($repo): ($err.msg)" }
  }
}
