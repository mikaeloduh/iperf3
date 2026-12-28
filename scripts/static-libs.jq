# Inventory columns: source package, version, archive and builder distribution.
def package($name; $version; $purl):
  {SPDXID: ("SPDXRef-Package-" + $name), name: $name, versionInfo: $version,
   downloadLocation: "NOASSERTION", filesAnalyzed: false,
   licenseConcluded: "NOASSERTION", licenseDeclared: "NOASSERTION",
   copyrightText: "NOASSERTION",
   externalRefs: [{referenceCategory: "PACKAGE-MANAGER", referenceType: "purl",
                   referenceLocator: $purl}]};

($inventory | split("\n") | map(select(length > 0) | split("\t"))) as $rows
| if $version == "" or ($rows | length) == 0 or
     any($rows[]; length != 4 or any(.[]; . == "") or (.[2] | endswith(".a") | not))
  then error("Missing iperf3 version or invalid static library inventory") else . end
| ($rows | map(.[3]) | unique) as $distros
| if ($distros | length) != 1 or ($distros[0] | test("^debian-[0-9]+$") | not)
  then error("Expected a single Debian release for static libraries") else . end
| ($rows | group_by(.[0:2]) | map(
    .[0] as [$name, $release, $archive, $distro]
    | package($name; $release; "pkg:deb/debian/\($name)@\($release | @uri)?arch=source&distro=\($distro)")
      + {comment: ("Linked archives: " + (map(.[2]) | unique | join(", ")))}
  )) as $libs
| (package("iperf3"; $version; "pkg:github/esnet/iperf@\($version)")
   | .licenseDeclared = "BSD-3-Clause-LBNL") as $app
| (.packages[] | select(.primaryPackagePurpose == "CONTAINER").SPDXID) as $image
| .packages += [$app] + $libs
| .relationships += [{spdxElementId: $image, relationshipType: "CONTAINS", relatedSpdxElement: $app.SPDXID}]
  + ($libs | map({spdxElementId: $app.SPDXID, relationshipType: "STATIC_LINK", relatedSpdxElement: .SPDXID}))
