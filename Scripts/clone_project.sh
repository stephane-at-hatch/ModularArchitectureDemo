#!/bin/bash

# ==============================================================================
# Clone and Rename Xcode Project
# ==============================================================================
# Usage: ./clone_project.sh <NewProjectName> <TargetDirectory>
#
# Example: ./clone_project.sh MyAwesomeApp ~/Source/Projects
#
# This will create ~/Source/Projects/MyAwesomeApp with all references renamed.
# ==============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ------------------------------------------------------------------------------
# Validate arguments
# ------------------------------------------------------------------------------

if [ $# -ne 2 ]; then
    echo -e "${RED}Error: Expected 2 arguments${NC}"
    echo "Usage: $0 <NewProjectName> <TargetDirectory>"
    echo "Example: $0 MyAwesomeApp ~/Source/Projects"
    exit 1
fi

NEW_NAME="$1"
TARGET_DIR="$2"
OLD_NAME="AppShell"

# Get the directory where this script lives (Scripts folder)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Template is the parent directory (project root)
TEMPLATE_DIR="$(dirname "$SCRIPT_DIR")"

# Expand ~ in target directory
TARGET_DIR="${TARGET_DIR/#\~/$HOME}"

# Destination path
DEST_DIR="$TARGET_DIR/$NEW_NAME"

# Validate new name (should be a valid identifier)
if [[ ! "$NEW_NAME" =~ ^[A-Za-z][A-Za-z0-9]*$ ]]; then
    echo -e "${RED}Error: Project name must start with a letter and contain only letters and numbers${NC}"
    exit 1
fi

# Check destination doesn't already exist
if [ -d "$DEST_DIR" ]; then
    echo -e "${RED}Error: Destination already exists: $DEST_DIR${NC}"
    exit 1
fi

# Check target directory exists
if [ ! -d "$TARGET_DIR" ]; then
    echo -e "${YELLOW}Creating target directory: $TARGET_DIR${NC}"
    mkdir -p "$TARGET_DIR"
fi

echo -e "${GREEN}Cloning project...${NC}"
echo "  Template: $TEMPLATE_DIR"
echo "  New Name: $NEW_NAME"
echo "  Destination: $DEST_DIR"
echo ""

# ------------------------------------------------------------------------------
# Copy the template (excluding .git, .build, DerivedData, etc.)
# ------------------------------------------------------------------------------

echo "📁 Copying template..."

rsync -a \
    --exclude='.git' \
    --exclude='.build' \
    --exclude='.swiftpm' \
    --exclude='DerivedData' \
    --exclude='*.xcuserstate' \
    --exclude='xcuserdata' \
    --exclude='.DS_Store' \
    --exclude='DependencyChecker' \
    --exclude='Scripts/clone_project.sh' \
    "$TEMPLATE_DIR/" "$DEST_DIR/"

# ------------------------------------------------------------------------------
# Rename directories (deepest first to avoid path issues)
# ------------------------------------------------------------------------------

echo "📂 Renaming directories..."

# Rename in order: deepest paths first
if [ -d "$DEST_DIR/${OLD_NAME}Tests" ]; then
    mv "$DEST_DIR/${OLD_NAME}Tests" "$DEST_DIR/${NEW_NAME}Tests"
fi

if [ -d "$DEST_DIR/${OLD_NAME}.xcworkspace" ]; then
    mv "$DEST_DIR/${OLD_NAME}.xcworkspace" "$DEST_DIR/${NEW_NAME}.xcworkspace"
fi

if [ -d "$DEST_DIR/${OLD_NAME}.xcodeproj" ]; then
    mv "$DEST_DIR/${OLD_NAME}.xcodeproj" "$DEST_DIR/${NEW_NAME}.xcodeproj"
fi

if [ -d "$DEST_DIR/${OLD_NAME}" ]; then
    mv "$DEST_DIR/${OLD_NAME}" "$DEST_DIR/${NEW_NAME}"
fi

# ------------------------------------------------------------------------------
# Rename files inside the app and test directories
# ------------------------------------------------------------------------------

echo "📄 Renaming files..."

# Rename AppShellApp.swift -> NewNameApp.swift
if [ -f "$DEST_DIR/${NEW_NAME}/${OLD_NAME}App.swift" ]; then
    mv "$DEST_DIR/${NEW_NAME}/${OLD_NAME}App.swift" "$DEST_DIR/${NEW_NAME}/${NEW_NAME}App.swift"
fi

# Rename AppShellTests.swift -> NewNameTests.swift
if [ -f "$DEST_DIR/${NEW_NAME}Tests/${OLD_NAME}Tests.swift" ]; then
    mv "$DEST_DIR/${NEW_NAME}Tests/${OLD_NAME}Tests.swift" "$DEST_DIR/${NEW_NAME}Tests/${NEW_NAME}Tests.swift"
fi

# ------------------------------------------------------------------------------
# Replace content in files
# ------------------------------------------------------------------------------

echo "✏️  Replacing content in files..."

# Function to replace in file (handles both macOS and Linux sed)
replace_in_file() {
    local file="$1"
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s/${OLD_NAME}/${NEW_NAME}/g" "$file"
    else
        sed -i "s/${OLD_NAME}/${NEW_NAME}/g" "$file"
    fi
}

# Replace in project.pbxproj
PBXPROJ="$DEST_DIR/${NEW_NAME}.xcodeproj/project.pbxproj"
if [ -f "$PBXPROJ" ]; then
    replace_in_file "$PBXPROJ"
    echo "  ✓ project.pbxproj"
fi

# Replace in xcworkspacedata files
find "$DEST_DIR" -name "contents.xcworkspacedata" -type f | while read -r file; do
    replace_in_file "$file"
    echo "  ✓ $(basename "$(dirname "$file")")/contents.xcworkspacedata"
done

# Replace in Swift files
find "$DEST_DIR/${NEW_NAME}" "$DEST_DIR/${NEW_NAME}Tests" -name "*.swift" -type f 2>/dev/null | while read -r file; do
    replace_in_file "$file"
    echo "  ✓ $(basename "$file")"
done

# Replace in check_dependencies.sh (needs special handling for the path)
CHECK_DEPS="$DEST_DIR/check_dependencies.sh"
if [ -f "$CHECK_DEPS" ]; then
    # Replace the entire DependencyChecker line to update both --app and --project
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|DependencyChecker --app ${OLD_NAME} --project .* --modules|DependencyChecker --app ${NEW_NAME} --project ${DEST_DIR} --modules|g" "$CHECK_DEPS"
    else
        sed -i "s|DependencyChecker --app ${OLD_NAME} --project .* --modules|DependencyChecker --app ${NEW_NAME} --project ${DEST_DIR} --modules|g" "$CHECK_DEPS"
    fi
    echo "  ✓ check_dependencies.sh"
fi

# Replace in any plist files
find "$DEST_DIR" -name "*.plist" -type f 2>/dev/null | while read -r file; do
    if grep -q "${OLD_NAME}" "$file" 2>/dev/null; then
        replace_in_file "$file"
        echo "  ✓ $(basename "$file")"
    fi
done

# ------------------------------------------------------------------------------
# Initialize fresh git repo (optional)
# ------------------------------------------------------------------------------

echo ""
read -p "Initialize a new git repository? (y/n) " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    cd "$DEST_DIR"
    git init
    git add .
    git commit -m "Initial commit: $NEW_NAME project from AppShell template"
    echo -e "${GREEN}  ✓ Git repository initialized${NC}"
fi

# ------------------------------------------------------------------------------
# Done!
# ------------------------------------------------------------------------------

echo ""
echo -e "${GREEN}✅ Project created successfully!${NC}"
echo ""
echo "  Location: $DEST_DIR"
echo ""
echo "Next steps:"
echo "  1. cd $DEST_DIR"
echo "  2. open ${NEW_NAME}.xcworkspace"
echo ""
