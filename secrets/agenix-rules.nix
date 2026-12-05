# Agenix rules: every host with a hosts/<host>/ssh_host_ed25519_key.pub decrypts every secret here,
# and the yubikey can decrypt, edit, and rekey them
let
  inherit (builtins)
    attrNames
    filter
    listToAttrs
    match
    pathExists
    readDir
    readFile
    replaceStrings
    ;

  trim = text: replaceStrings [ "\n" ] [ "" ] text;

  yubikey = trim (readFile ./yubikey-recipient.txt);

  hostKeys =
    readDir ../hosts
    |> attrNames
    |> map (host: ../hosts/${host}/ssh_host_ed25519_key.pub)
    |> filter pathExists
    |> map (file: trim (readFile file));
in
readDir ./.
|> attrNames
|> filter (name: match ".*\\.age" name != null)
|> map (name: {
  inherit name;
  value = {
    publicKeys = hostKeys ++ [ yubikey ];
    armor = true;
  };
})
|> listToAttrs
