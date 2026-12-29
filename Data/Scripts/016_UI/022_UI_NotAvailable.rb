#===============================================================================
# Features that aren't part of this base. Each of the methods below used to open
# the screen of a feature; now they only show a message. To add one of those
# features back, define its method again in a script placed after this one.
#===============================================================================
def pbFeatureNotAvailable
  pbMessage(_INTL("This UI/feature is not available."))
  return false
end

# Mini-games
def pbDuel(*_args);          return pbFeatureNotAvailable; end
def pbTriadDuel(*_args);     return pbFeatureNotAvailable; end
def pbCanTriadDuel?;         return false;                 end
def pbBuyTriads;             return pbFeatureNotAvailable; end
def pbSellTriads;            return pbFeatureNotAvailable; end
def pbTriadList;             return pbFeatureNotAvailable; end
def pbGiveTriadCard(*_args); return pbFeatureNotAvailable; end
def pbSlotMachine(*_args);   return pbFeatureNotAvailable; end
def pbVoltorbFlip;           return pbFeatureNotAvailable; end
def pbMiningGame;            return pbFeatureNotAvailable; end
def pbTilePuzzle(*_args);    return pbFeatureNotAvailable; end

# Battle Frontier
def pbInChallenge?;            return false;                 end
def pbBattlePointShop(*_args); return pbFeatureNotAvailable; end

# Move Reminder
def pbRelearnMoveScreen(*_args); return pbFeatureNotAvailable; end

# Purify Chamber
def pbPurifyChamber; return pbFeatureNotAvailable; end

# Mystery Gift
def pbDownloadMysteryGift(*_args); return pbFeatureNotAvailable; end
def pbManageMysteryGifts;          return pbFeatureNotAvailable; end
def pbCreateMysteryGift(*_args);   return pbFeatureNotAvailable; end
def pbReceiveMysteryGift(*_args);  return pbFeatureNotAvailable; end
def pbNextMysteryGiftID;           return 0;                     end
