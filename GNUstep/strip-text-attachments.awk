#
# Remove embedded pictures (NSTextAttachment) from an old-format (IB 3) xib.
# GNUstep cannot decode the Apple RTFD file wrapper such a picture is stored
# in, and then refuses to load the whole xib. Used only by the GNUstep
# build, on the copy it puts in the bundle; the source xib is left alone.
#
# Relies on Interface Builder's consistent indentation: the attachment's
# closing tag has the same indent as its opening tag.
#

skip { if ($0 == indent "</object>") skip = 0; next }

/<object class="NSTextAttachment">$/ {
    match($0, /^[ \t]*/)
    indent = substr($0, 1, RLENGTH)
    skip = 1
    next
}

# The attribute key that went with the attachment.
/<string>NSAttachment<\/string>/ && !dropped { dropped = 1; next }

{ print }
