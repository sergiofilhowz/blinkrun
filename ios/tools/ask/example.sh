#!/bin/bash
# Asks with ios/example as it is on origin/ios-stage-1: what our tests claim of Apple's, asked of Apple's.
set -e
here=$(cd "$(dirname "$0")" && pwd) Q=/home/sergio/.local/share/iii/claude-accounts/account-5/jobs/cda5d477/tmp/perguntas
to=$Q/ios-ask-example; rm -f "$to/ready"; rm -rf "$to/Project"; mkdir -p "$to/Project"
cd "$here"; git fetch -q; top=$(git rev-parse --show-toplevel)
git -C "$top" archive origin/ios-stage-1 ios/example | tar -x --strip-components=2 -C "$to/Project"
mkdir -p "$to/Project/Example.xcodeproj/xcshareddata/xcschemes"
ref() { echo "<BuildableReference BuildableIdentifier=\"primary\" BlueprintIdentifier=\"$1\" BuildableName=\"$2\" BlueprintName=\"$3\" ReferencedContainer=\"container:Example.xcodeproj\"/>"; }
app=$(ref B00000000000000000000002 App.app App) tests=$(ref B00000000000000000000003 AppTests.xctest AppTests)
entry='<BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="NO" buildForArchiving="NO" buildForAnalyzing="NO">'
cat > "$to/Project/Example.xcodeproj/xcshareddata/xcschemes/App.xcscheme" <<X
<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2700" version="1.7">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries>$entry$app</BuildActionEntry>$entry$tests</BuildActionEntry></BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.PosixSpawn" shouldUseLaunchSchemeArgsEnv="NO"><Testables><TestableReference skipped="NO" parallelizable="NO">$tests</TestableReference></Testables></TestAction>
</Scheme>
X
echo "Whether the tests of ios/example hold at Apple's, at $(git rev-parse --short origin/ios-stage-1)
project: Example.xcodeproj
scheme: App" > "$to/settings.txt"
"$Q/ask" check ios-ask-example
