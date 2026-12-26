using CrestCore.Application;
using CrestCore.Domain;

namespace CrestCore.Contracts;

#region Types

/// A look with the core's range rules applied, as `NormalizeBranding` answers it.
public sealed record NormalizedBranding(SpaceBranding Branding);

#endregion

/// `Branding` with the core's range rules applied, as a Space keeps it. It
/// reads no state, so a host may ask it without an app. Arma's themes, folder
/// colors and terminal shape a look in Swift before a Space wears it, where
/// Crest's own editors ask the core for each edit, so they normalize here.
public sealed record NormalizeBranding(SpaceBranding Branding) : StandaloneQuery<NormalizedBranding> {
    #region Actions - Answering

    internal override NormalizedBranding Answer(StandaloneContext context) => new(SpaceBranding.Normalized(Branding));

    #endregion
}
