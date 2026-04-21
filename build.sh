#!/bin/bash
#
# KernelSU Debloater Module Build Script
# 生成标准 KernelSU 模块 zip 包
#

set -e

# Configuration
MODULE_NAME="debloater"
VERSION_FILE="module.prop"
OUTPUT_DIR="dist"
ZIP_NAME="${MODULE_NAME}.zip"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Get version from module.prop
get_version() {
    if [ -f "$VERSION_FILE" ]; then
        grep "^version=" "$VERSION_FILE" | cut -d'=' -f2
    else
        log_error "module.prop not found!"
        exit 1
    fi
}

# Validate required files
validate_files() {
    local missing=0
    
    log_info "Validating required files..."
    
    local required_files=(
        "module.prop"
        "post-fs-data.sh"
        "customize.sh"
        "webroot/index.html"
    )
    
    for file in "${required_files[@]}"; do
        if [ ! -f "$file" ]; then
            log_error "Missing required file: $file"
            missing=1
        else
            log_info "✓ Found: $file"
        fi
    done
    
    if [ $missing -eq 1 ]; then
        log_error "Validation failed! Missing required files."
        exit 1
    fi
    
    log_info "All required files present."
}

# Create build directory
setup_build_dir() {
    local version=$(get_version)
    
    log_info "Building version: $version"
    
    # Clean and create output directory
    rm -rf "$OUTPUT_DIR"
    mkdir -p "$OUTPUT_DIR"
    
    cp module.prop "$OUTPUT_DIR/"
    cp post-fs-data.sh "$OUTPUT_DIR/"
    cp customize.sh "$OUTPUT_DIR/"
    cp -r webroot "$OUTPUT_DIR/"
    
    log_info "Files copied to $OUTPUT_DIR/"
}

# Generate module.prop with dynamic version (optional enhancement)
generate_module_prop() {
    local version=$1
    local output_file="$OUTPUT_DIR/module.prop"
    
    # If module.prop already exists, skip generation
    # This script uses the existing module.prop as-is
    # To generate dynamically, uncomment below:
    #
    # cat > "$output_file" << EOF
    # id=${MODULE_NAME}
    # name=KernelSU ${MODULE_NAME^^}
    # version=${version}
    # versionCode=1
    # author=mannix
    # description=System app debloater tool for KernelSU
    # EOF
    #
    log_info "Using existing module.prop"
}

# Set correct permissions
set_permissions() {
    log_info "Setting file permissions..."
    
    chmod 755 "$OUTPUT_DIR/post-fs-data.sh"
    chmod 755 "$OUTPUT_DIR/customize.sh"
    
    # Directories should be accessible
    find "$OUTPUT_DIR" -type d -exec chmod 755 {} \;
    
    log_info "Permissions set correctly."
}

# Create zip package
create_zip() {
    log_info "Creating zip package..."
    
    # Get absolute path
    local abs_output_dir=$(cd "$OUTPUT_DIR" && pwd)
    local zip_path="$abs_output_dir/$ZIP_NAME"
    
    # Create zip with proper structure for KernelSU
    # Use -X to exclude extra file attributes
    # Use -r for recursive
    (cd "$abs_output_dir" && zip -r -X "$zip_path" .)
    
    if [ -f "$zip_path" ]; then
        local size=$(du -h "$zip_path" | cut -f1)
        log_info "✓ Created: $zip_path ($size)"
    else
        log_error "Failed to create zip file!"
        exit 1
    fi
}

validate_zip() {
    log_info "Validating zip integrity..."
    
    local zip_path="$OUTPUT_DIR/$ZIP_NAME"
    
    if [ ! -f "$zip_path" ]; then
        log_error "Zip file not found: $zip_path"
        exit 1
    fi
    
    log_info "Zip contents:"
    unzip -l "$zip_path"
    
    local required_entries=(
        "module.prop"
        "post-fs-data.sh"
        "customize.sh"
        "webroot/index.html"
    )
    
    local missing_entries=0
    for entry in "${required_entries[@]}"; do
        if ! unzip -l "$zip_path" | grep -q "$entry"; then
            log_error "Missing in zip: $entry"
            missing_entries=1
        fi
    done
    
    if [ $missing_entries -eq 1 ]; then
        log_error "Zip validation failed! Missing required entries."
        exit 1
    fi
    
    log_info "✓ Zip validation passed!"
}

# Print summary
print_summary() {
    local version=$(get_version)
    
    echo ""
    echo "=========================================="
    echo -e "${GREEN}Build Complete!${NC}"
    echo "=========================================="
    echo "Module Name: $MODULE_NAME"
    echo "Version:     $version"
    echo "Output File: $(pwd)/$OUTPUT_DIR/$ZIP_NAME"
    echo "=========================================="
    echo ""
    echo "Next steps:"
    echo "1. Copy $OUTPUT_DIR/$ZIP_NAME to your Android device"
    echo "2. Open KernelSU Manager → Modules → Install Module"
    echo "3. Select the ZIP file and confirm installation"
    echo "4. Reboot device"
    echo ""
}

# Main execution
main() {
    log_info "Starting build process for $MODULE_NAME module..."
    echo ""
    
    validate_files
    setup_build_dir
    set_permissions
    create_zip
    validate_zip
    print_summary
}

# Run main function
main "$@"
