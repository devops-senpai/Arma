using CrestCore.Application;

namespace CrestCore.Contracts;

/// Arma's row of a folder's menu: back to the Space's folder colors.
public sealed partial class FolderMenuAction {
    #region Static Variables

    /// Takes the folder's own colors off, and the ones the Space's looks keep
    /// for its path, for a folder that wears either.
    public static readonly FolderMenuAction UseSpaceFolderColors = Requesting(name: "useSpaceFolderColors",
        MenuLabel.UseSpaceFolderColors, symbol: "arrow.uturn.backward",
        subject => new Contracts.UseSpaceFolderColors(subject.SpaceId, subject.Folder.Id), WearsOwnColors);

    #endregion

    #region Actions - Colors

    /// Whether `subject`'s folder wears colors other than its Space's: one it
    /// holds itself past the default every folder starts with, or ones either
    /// of the Space's looks keeps for its path.
    private static bool WearsOwnColors(FolderMenuSubject subject) {
        var space = subject.Scope.Space;
        if (subject.Folder.Color is { } color && color != FolderState.DefaultColor) return true;
        string path = ColorPath(space, subject.Folder);
        return space.Settings.Look.Dress?.Folders?.Overrides?.For(path) is not null
            || space.Settings.DarkLook.Dress?.Folders?.Overrides?.For(path) is not null;
    }

    /// The path a look names a folder's colors by: a dot and each folder's
    /// title from the top level down, such as `.HomeLab.proxmox`, as the
    /// Mac's `SpaceModel.folderPath(of:)` spells it.
    private static string ColorPath(SpaceState space, FolderState folder) {
        var titles = new List<string> { folder.Title };
        var visited = new HashSet<Guid> { folder.Id };
        var parentId = folder.ParentId;
        while (parentId is { } id && visited.Add(id) && space.Folders.FirstOrDefault(parent => parent.Id == id) is { } parent) {
            titles.Insert(0, parent.Title);
            parentId = parent.ParentId;
        }
        return "." + string.Join(".", titles);
    }

    #endregion
}
