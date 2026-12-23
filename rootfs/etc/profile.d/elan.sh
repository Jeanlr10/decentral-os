# Lean 4 (elan / lake) for verifying LexMesh formal contracts
export ELAN_HOME=/opt/elan
case ":${PATH}:" in
  *":${ELAN_HOME}/bin:"*) ;;
  *) export PATH="${ELAN_HOME}/bin:${PATH}" ;;
esac
