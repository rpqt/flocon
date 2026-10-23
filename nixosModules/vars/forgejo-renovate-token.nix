# Forgejo access token for the renovate user, shared between the machine
# hosting forgejo (which imports its hash) and the one running renovate.
#
# Forgejo only stores pbkdf2(token, salt) and the last 8 chars of the token,
# so we can mint the token here and insert the matching row in its database.
# See models/auth/access_token.go in forgejo.
{ pkgs, ... }:
{
  clan.core.vars.generators.forgejo-renovate-token = {
    share = true;
    files.token = { };
    # Safe to publish: forgejo stores the last 8 chars in clear too, and
    # brute-forcing the remaining 128 random bits is not feasible.
    files.salt.secret = false;
    files.hash.secret = false;
    files.last-eight.secret = false;
    runtimeInputs = [ pkgs.python3 ];
    script = ''
      python3 - <<'EOF'
      import hashlib, os, secrets, string

      out = os.environ["out"]
      # Same shapes as forgejo's generateAccessToken
      token = secrets.token_hex(20)
      alphabet = string.ascii_letters + string.digits + "+/"
      salt = "".join(secrets.choice(alphabet) for _ in range(22))
      hash = hashlib.pbkdf2_hmac("sha256", token.encode(), salt.encode(), 10000, 50).hex()

      for name, value in [
          ("token", token),
          ("salt", salt),
          ("hash", hash),
          ("last-eight", token[-8:]),
      ]:
          with open(os.path.join(out, name), "w") as f:
              f.write(value)
      EOF
    '';
  };
}
