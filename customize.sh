#!/system/bin/sh

chmod -R 755 "$MODPATH/webroot"

# Copy existing disabled.list from system directory if exists
if [ -f /data/adb/modules/debloater/disabled.list ]; then
    cp /data/adb/modules/debloater/disabled.list $MODPATH/disabled.list
fi

# Install to system directory
mkdir -p /data/adb/modules/debloater
[ -f /data/adb/modules/debloater/disabled.list ] || cp $MODPATH/disabled.list /data/adb/modules/debloater/disabled.list

ui_print "Debloater module installed"
