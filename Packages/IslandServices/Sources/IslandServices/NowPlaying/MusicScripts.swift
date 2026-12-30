enum MusicScripts {
    static let bundleID = "com.apple.Music"

    static let query = PlayerScripts.wrap(
        bundleID,
        """
        if player state is stopped then return {"stopped"}
            set t to current track
            return {player state as text, name of t, artist of t, album of t, duration of t, player position, persistent ID of t, sound volume}
        """)

    static let artwork = PlayerScripts.wrap(
        bundleID,
        "if (count of artworks of current track) > 0 then return raw data of artwork 1 of current track")

    static let upNext = PlayerScripts.wrap(
        bundleID,
        """
        if player state is stopped then return {}
        try
            set curIdx to index of current track
            set pl to current playlist
            set totalCount to count of tracks of pl
            set outList to {}
            repeat with i from (curIdx + 1) to (curIdx + 3)
                if i <= totalCount then
                    set nt to track i of pl
                    set end of outList to ((persistent ID of nt) & "\t" & (name of nt) & "\t" & (artist of nt))
                end if
            end repeat
            return outList
        on error
            return {}
        end try
        """)

    static func command(_ command: PlaybackCommand) -> String {
        PlayerScripts.wrap(bundleID, PlayerScripts.command(command))
    }
}
