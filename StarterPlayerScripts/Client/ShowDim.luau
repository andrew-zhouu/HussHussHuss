-- Dims a venue for the PERFORMER ONLY: the dark passages of the advanced show-offs (the Tornado's
-- sinking lights, the Galaxy's lights down, ASCENSION's blackout). Nobody else's picture goes
-- darker because someone showed off.
--
-- The interface is fixed; a move's effects module calls it and never touches the venue's lights
-- itself. This file is still a STUB (the two functions do nothing); the Tornado's workstream owns
-- the implementation. Whatever it does must always let go when the move ends, however it ends.

local ShowDim = {}

-- level: 0 = the venue as it is, 1 = dark. seconds: how long the change takes (default: at once).
function ShowDim.set(_venueId: string, _level: number, _seconds: number?) end

-- Back to the venue as it is.
function ShowDim.release(_seconds: number?) end

return ShowDim
