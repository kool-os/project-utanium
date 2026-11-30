import datetime, glob, gzip, hashlib, lzma, os, subprocess, sys

site, suite = sys.argv[1], sys.argv[2]
arch, comp = "amd64", "main"

def digests(data):
    return {n: hashlib.new(n, data).hexdigest() for n in ("md5", "sha1", "sha256", "sha512")}

def file_digests(path):
    hs = {n: hashlib.new(n) for n in ("md5", "sha1", "sha256", "sha512")}
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            for h in hs.values():
                h.update(chunk)
    return {k: v.hexdigest() for k, v in hs.items()}

entries = []
for root, _dirs, files in os.walk(os.path.join(site, "pool")):
    for name in sorted(files):
        if not name.endswith(".deb"):
            continue
        full = os.path.join(root, name)
        rel = os.path.relpath(full, site).replace(os.sep, "/")
        control = subprocess.run(["dpkg-deb", "-f", full], check=True, capture_output=True, text=True).stdout.rstrip("\n")
        d = file_digests(full)
        entries.append(
            control + "\n"
            + f"Filename: {rel}\nSize: {os.path.getsize(full)}\n"
            + f"MD5sum: {d['md5']}\nSHA1: {d['sha1']}\nSHA256: {d['sha256']}\nSHA512: {d['sha512']}\n"
        )
if not entries:
    sys.exit("no .deb files found in pool/")
entries.sort()

dist = os.path.join(site, "dists", suite)
bindir = os.path.join(dist, comp, f"binary-{arch}")
os.makedirs(bindir, exist_ok=True)
packages = "\n".join(entries).encode()
blobs = {
    "Packages": packages,
    "Packages.gz": gzip.compress(packages, 9, mtime=0),
    "Packages.xz": lzma.compress(packages, preset=9),
}
for name, data in blobs.items():
    with open(os.path.join(bindir, name), "wb") as f:
        f.write(data)

lines = [
    "Origin: Utanium",
    "Label: Utanium",
    f"Suite: {suite}",
    f"Codename: {suite}",
    "Date: " + datetime.datetime.now(datetime.timezone.utc).strftime("%a, %d %b %Y %H:%M:%S UTC"),
    f"Architectures: {arch}",
    f"Components: {comp}",
    "Description: Project Utanium APT repository",
]
for label, algo in (("MD5Sum", "md5"), ("SHA1", "sha1"), ("SHA256", "sha256"), ("SHA512", "sha512")):
    lines.append(f"{label}:")
    for name, data in blobs.items():
        lines.append(" %s %16d %s/binary-%s/%s" % (digests(data)[algo], len(data), comp, arch, name))
with open(os.path.join(dist, "Release"), "w") as f:
    f.write("\n".join(lines) + "\n")
print(f"repo index built: {len(entries)} package version(s)")
