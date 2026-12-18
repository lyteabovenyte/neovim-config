-- Fallback when ty is absent.
return {
  settings = {
    basedpyright = {
      disableOrganizeImports = true, -- ruff's job
      analysis = { typeCheckingMode = "standard", diagnosticMode = "openFilesOnly" },
    },
  },
}
