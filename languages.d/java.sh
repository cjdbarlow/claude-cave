#!/bin/bash
# Java: JDK readable; Maven and Gradle caches moved into the cave. ~/.m2 and ~/.gradle aren't
# readable: they aren't used here and can hold repository passwords and signing keys.
# Untested: Maven/Gradle builds with dependencies.
# Known limit: Maven splits MAVEN_OPTS on spaces, so its cache setting breaks if the project's
# path contains a space.
j="$(command -v java)" || exit 0
# /usr/bin/java is a stub that only finds a JDK installed in /Library/Java; without one, skip.
if [ "$j" = /usr/bin/java ] && ! /usr/libexec/java_home >/dev/null 2>&1; then exit 0; fi
[ -d /Library/Java/JavaVirtualMachines ] && echo "read /Library/Java/JavaVirtualMachines"
jh="$(/usr/libexec/java_home 2>/dev/null)"
[ -n "$jh" ] && echo "read $jh"
echo "env MAVEN_OPTS=-Dmaven.repo.local=$CAVE_STATE/m2"
echo "env GRADLE_USER_HOME=$CAVE_STATE/gradle"
