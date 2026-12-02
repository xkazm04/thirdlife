# Fixture block for 355-gate-manifest.sh (never Godot): two passing cases, and FX_ONE for 020-fx-two.sh.
# TL_FX_DUP=1 makes it print fx.one a second time (the duplicate case of the manifest law).
FX_ONE=set
verdict fx.one ""
verdict fx.two ""
[ -z "${TL_FX_DUP:-}" ] || verdict fx.one ""
