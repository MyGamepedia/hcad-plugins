//	StudioHdr is a SourcePawn library (.inc) that lets developers get information about entity models.
//	Copyright (C) 2021  Natanel 'LuqS' Shitrit

//	This program is free software: you can redistribute it and/or modify
//	it under the terms of the GNU General Public License as published by
//	the Free Software Foundation, either version 3 of the License, or
//	(at your option) any later version.

//	This program is distributed in the hope that it will be useful,
//	but WITHOUT ANY WARRANTY; without even the implied warranty of
//	MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//	GNU General Public License for more details.

//	You should have received a copy of the GNU General Public License
//	along with this program.  If not, see <https://www.gnu.org/licenses/>.

#if defined _studio_hdr_included
 #endinput
#endif
#define _studio_hdr_included

#include <sdktools>

#pragma semicolon 1
#pragma newdecls required

// StudioHdr 2.0.1: SourceMod 1.13 with native int64 addresses.
#if SOURCEMOD_V_MAJOR < 1 || (SOURCEMOD_V_MAJOR == 1 && SOURCEMOD_V_MINOR < 13)
 #error StudioHdr 2 requires SourceMod 1.13 with int64 Address and matching compiler/includes.
#endif

#define STUDIOHDR_VERSION "2.0.1"
#define STUDIOHDR_INVALID_OFFSET -1

enum struct studiohdr_t
{
	int size;
	int id;
	int version;
	int checksum;
	int name;
	int length;
	int eyeposition;
	int illumposition;
	int hull_min;
	int hull_max;
	int view_bbmin;
	int view_bbmax;
	int flags;
	int numbones;
	int boneindex;
	int numbonecontrollers;
	int bonecontrollerindex;
	int numhitboxsets;
	int hitboxsetindex;
	int numlocalanim;
	int localanimindex;
	int numlocalseq;
	int localseqindex;
	int activitylistversion;
	int eventsindexed;
	int numtextures;
	int textureindex;
	int numcdtextures;
	int cdtextureindex;
	int numskinref;
	int numskinfamilies;
	int skinindex;
	int numbodyparts;
	int bodypartindex;
	int numlocalattachments;
	int localattachmentindex;
	int numlocalnodes;
	int localnodeindex;
	int localnodenameindex;
	int numflexdesc;
	int flexdescindex;
	int numflexcontrollers;
	int flexcontrollerindex;
	int numflexrules;
	int flexruleindex;
	int numikchains;
	int ikchainindex;
	int nummouths;
	int mouthindex;
	int numlocalposeparameters;
	int localposeparamindex;
	int surfacepropindex;
	int keyvalueindex;
	int keyvaluesize;
	int numlocalikautoplaylocks;
	int localikautoplaylockindex;
	int mass;
	int contents;
	int numincludemodels;
	int includemodelindex;
	int szanimblocknameindex;
	int numanimblocks;
	int animblockindex;
	int bonetablebynameindex;
	int constdirectionallightdot;
	int rootLOD;
	int numAllowedRootLODs;
	int numflexcontrollerui;
	int flexcontrolleruiindex;
	int flVertAnimFixedPointScale;
	int surfacepropLookup;
	int studiohdr2index;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] studiohdr_t::id
		if ((this.id = gamedata.GetOffset("studiohdr_t::id")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::id' offset.");
		}

		// [offset] studiohdr_t::version
		if ((this.version = gamedata.GetOffset("studiohdr_t::version")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::version' offset.");
		}

		// [offset] studiohdr_t::checksum
		if ((this.checksum = gamedata.GetOffset("studiohdr_t::checksum")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::checksum' offset.");
		}

		// [offset] studiohdr_t::name
		if ((this.name = gamedata.GetOffset("studiohdr_t::name")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::name' offset.");
		}

		// [offset] studiohdr_t::length
		if ((this.length = gamedata.GetOffset("studiohdr_t::length")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::length' offset.");
		}

		// [offset] studiohdr_t::eyeposition
		if ((this.eyeposition = gamedata.GetOffset("studiohdr_t::eyeposition")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::eyeposition' offset.");
		}

		// [offset] studiohdr_t::illumposition
		if ((this.illumposition = gamedata.GetOffset("studiohdr_t::illumposition")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::illumposition' offset.");
		}

		// [offset] studiohdr_t::hull_min
		if ((this.hull_min = gamedata.GetOffset("studiohdr_t::hull_min")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::hull_min' offset.");
		}

		// [offset] studiohdr_t::hull_max
		if ((this.hull_max = gamedata.GetOffset("studiohdr_t::hull_max")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::hull_max' offset.");
		}

		// [offset] studiohdr_t::view_bbmin
		if ((this.view_bbmin = gamedata.GetOffset("studiohdr_t::view_bbmin")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::view_bbmin' offset.");
		}

		// [offset] studiohdr_t::view_bbmax
		if ((this.view_bbmax = gamedata.GetOffset("studiohdr_t::view_bbmax")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::view_bbmax' offset.");
		}

		// [offset] studiohdr_t::flags
		if ((this.flags = gamedata.GetOffset("studiohdr_t::flags")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::flags' offset.");
		}

		// [offset] studiohdr_t::numbones
		if ((this.numbones = gamedata.GetOffset("studiohdr_t::numbones")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numbones' offset.");
		}

		// [offset] studiohdr_t::boneindex
		if ((this.boneindex = gamedata.GetOffset("studiohdr_t::boneindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::boneindex' offset.");
		}

		// [offset] studiohdr_t::numbonecontrollers
		if ((this.numbonecontrollers = gamedata.GetOffset("studiohdr_t::numbonecontrollers")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numbonecontrollers' offset.");
		}

		// [offset] studiohdr_t::bonecontrollerindex
		if ((this.bonecontrollerindex = gamedata.GetOffset("studiohdr_t::bonecontrollerindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::bonecontrollerindex' offset.");
		}

		// [offset] studiohdr_t::numhitboxsets
		if ((this.numhitboxsets = gamedata.GetOffset("studiohdr_t::numhitboxsets")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numhitboxsets' offset.");
		}

		// [offset] studiohdr_t::hitboxsetindex
		if ((this.hitboxsetindex = gamedata.GetOffset("studiohdr_t::hitboxsetindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::hitboxsetindex' offset.");
		}

		// [offset] studiohdr_t::numlocalanim
		if ((this.numlocalanim = gamedata.GetOffset("studiohdr_t::numlocalanim")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numlocalanim' offset.");
		}

		// [offset] studiohdr_t::localanimindex
		if ((this.localanimindex = gamedata.GetOffset("studiohdr_t::localanimindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::localanimindex' offset.");
		}

		// [offset] studiohdr_t::numlocalseq
		if ((this.numlocalseq = gamedata.GetOffset("studiohdr_t::numlocalseq")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numlocalseq' offset.");
		}

		// [offset] studiohdr_t::localseqindex
		if ((this.localseqindex = gamedata.GetOffset("studiohdr_t::localseqindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::localseqindex' offset.");
		}

		// [offset] studiohdr_t::activitylistversion
		if ((this.activitylistversion = gamedata.GetOffset("studiohdr_t::activitylistversion")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::activitylistversion' offset.");
		}

		// [offset] studiohdr_t::eventsindexed
		if ((this.eventsindexed = gamedata.GetOffset("studiohdr_t::eventsindexed")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::eventsindexed' offset.");
		}

		// [offset] studiohdr_t::numtextures
		if ((this.numtextures = gamedata.GetOffset("studiohdr_t::numtextures")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numtextures' offset.");
		}

		// [offset] studiohdr_t::textureindex
		if ((this.textureindex = gamedata.GetOffset("studiohdr_t::textureindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::textureindex' offset.");
		}

		// [offset] studiohdr_t::numcdtextures
		if ((this.numcdtextures = gamedata.GetOffset("studiohdr_t::numcdtextures")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numcdtextures' offset.");
		}

		// [offset] studiohdr_t::cdtextureindex
		if ((this.cdtextureindex = gamedata.GetOffset("studiohdr_t::cdtextureindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::cdtextureindex' offset.");
		}

		// [offset] studiohdr_t::numskinref
		if ((this.numskinref = gamedata.GetOffset("studiohdr_t::numskinref")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numskinref' offset.");
		}

		// [offset] studiohdr_t::numskinfamilies
		if ((this.numskinfamilies = gamedata.GetOffset("studiohdr_t::numskinfamilies")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numskinfamilies' offset.");
		}

		// [offset] studiohdr_t::skinindex
		if ((this.skinindex = gamedata.GetOffset("studiohdr_t::skinindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::skinindex' offset.");
		}

		// [offset] studiohdr_t::numbodyparts
		if ((this.numbodyparts = gamedata.GetOffset("studiohdr_t::numbodyparts")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numbodyparts' offset.");
		}

		// [offset] studiohdr_t::bodypartindex
		if ((this.bodypartindex = gamedata.GetOffset("studiohdr_t::bodypartindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::bodypartindex' offset.");
		}

		// [offset] studiohdr_t::numlocalattachments
		if ((this.numlocalattachments = gamedata.GetOffset("studiohdr_t::numlocalattachments")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numlocalattachments' offset.");
		}

		// [offset] studiohdr_t::localattachmentindex
		if ((this.localattachmentindex = gamedata.GetOffset("studiohdr_t::localattachmentindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::localattachmentindex' offset.");
		}

		// [offset] studiohdr_t::numlocalnodes
		if ((this.numlocalnodes = gamedata.GetOffset("studiohdr_t::numlocalnodes")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numlocalnodes' offset.");
		}

		// [offset] studiohdr_t::localnodeindex
		if ((this.localnodeindex = gamedata.GetOffset("studiohdr_t::localnodeindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::localnodeindex' offset.");
		}

		// [offset] studiohdr_t::localnodenameindex
		if ((this.localnodenameindex = gamedata.GetOffset("studiohdr_t::localnodenameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::localnodenameindex' offset.");
		}

		// [offset] studiohdr_t::numflexdesc
		if ((this.numflexdesc = gamedata.GetOffset("studiohdr_t::numflexdesc")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numflexdesc' offset.");
		}

		// [offset] studiohdr_t::flexdescindex
		if ((this.flexdescindex = gamedata.GetOffset("studiohdr_t::flexdescindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::flexdescindex' offset.");
		}

		// [offset] studiohdr_t::numflexcontrollers
		if ((this.numflexcontrollers = gamedata.GetOffset("studiohdr_t::numflexcontrollers")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numflexcontrollers' offset.");
		}

		// [offset] studiohdr_t::flexcontrollerindex
		if ((this.flexcontrollerindex = gamedata.GetOffset("studiohdr_t::flexcontrollerindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::flexcontrollerindex' offset.");
		}

		// [offset] studiohdr_t::numflexrules
		if ((this.numflexrules = gamedata.GetOffset("studiohdr_t::numflexrules")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numflexrules' offset.");
		}

		// [offset] studiohdr_t::flexruleindex
		if ((this.flexruleindex = gamedata.GetOffset("studiohdr_t::flexruleindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::flexruleindex' offset.");
		}

		// [offset] studiohdr_t::numikchains
		if ((this.numikchains = gamedata.GetOffset("studiohdr_t::numikchains")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numikchains' offset.");
		}

		// [offset] studiohdr_t::ikchainindex
		if ((this.ikchainindex = gamedata.GetOffset("studiohdr_t::ikchainindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::ikchainindex' offset.");
		}

		// [offset] studiohdr_t::nummouths
		if ((this.nummouths = gamedata.GetOffset("studiohdr_t::nummouths")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::nummouths' offset.");
		}

		// [offset] studiohdr_t::mouthindex
		if ((this.mouthindex = gamedata.GetOffset("studiohdr_t::mouthindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::mouthindex' offset.");
		}

		// [offset] studiohdr_t::numlocalposeparameters
		if ((this.numlocalposeparameters = gamedata.GetOffset("studiohdr_t::numlocalposeparameters")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numlocalposeparameters' offset.");
		}

		// [offset] studiohdr_t::localposeparamindex
		if ((this.localposeparamindex = gamedata.GetOffset("studiohdr_t::localposeparamindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::localposeparamindex' offset.");
		}

		// [offset] studiohdr_t::surfacepropindex
		if ((this.surfacepropindex = gamedata.GetOffset("studiohdr_t::surfacepropindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::surfacepropindex' offset.");
		}

		// [offset] studiohdr_t::keyvalueindex
		if ((this.keyvalueindex = gamedata.GetOffset("studiohdr_t::keyvalueindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::keyvalueindex' offset.");
		}

		// [offset] studiohdr_t::keyvaluesize
		if ((this.keyvaluesize = gamedata.GetOffset("studiohdr_t::keyvaluesize")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::keyvaluesize' offset.");
		}

		// [offset] studiohdr_t::numlocalikautoplaylocks
		if ((this.numlocalikautoplaylocks = gamedata.GetOffset("studiohdr_t::numlocalikautoplaylocks")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numlocalikautoplaylocks' offset.");
		}

		// [offset] studiohdr_t::localikautoplaylockindex
		if ((this.localikautoplaylockindex = gamedata.GetOffset("studiohdr_t::localikautoplaylockindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::localikautoplaylockindex' offset.");
		}

		// [offset] studiohdr_t::mass
		if ((this.mass = gamedata.GetOffset("studiohdr_t::mass")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::mass' offset.");
		}

		// [offset] studiohdr_t::contents
		if ((this.contents = gamedata.GetOffset("studiohdr_t::contents")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::contents' offset.");
		}

		// [offset] studiohdr_t::numincludemodels
		if ((this.numincludemodels = gamedata.GetOffset("studiohdr_t::numincludemodels")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numincludemodels' offset.");
		}

		// [offset] studiohdr_t::includemodelindex
		if ((this.includemodelindex = gamedata.GetOffset("studiohdr_t::includemodelindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::includemodelindex' offset.");
		}

		// [offset] studiohdr_t::szanimblocknameindex
		if ((this.szanimblocknameindex = gamedata.GetOffset("studiohdr_t::szanimblocknameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::szanimblocknameindex' offset.");
		}

		// [offset] studiohdr_t::numanimblocks
		if ((this.numanimblocks = gamedata.GetOffset("studiohdr_t::numanimblocks")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numanimblocks' offset.");
		}

		// [offset] studiohdr_t::animblockindex
		if ((this.animblockindex = gamedata.GetOffset("studiohdr_t::animblockindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::animblockindex' offset.");
		}

		// [offset] studiohdr_t::bonetablebynameindex
		if ((this.bonetablebynameindex = gamedata.GetOffset("studiohdr_t::bonetablebynameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::bonetablebynameindex' offset.");
		}

		// [offset] studiohdr_t::constdirectionallightdot
		if ((this.constdirectionallightdot = gamedata.GetOffset("studiohdr_t::constdirectionallightdot")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::constdirectionallightdot' offset.");
		}

		// [offset] studiohdr_t::rootLOD
		if ((this.rootLOD = gamedata.GetOffset("studiohdr_t::rootLOD")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::rootLOD' offset.");
		}

		// [offset] studiohdr_t::numAllowedRootLODs
		if ((this.numAllowedRootLODs = gamedata.GetOffset("studiohdr_t::numAllowedRootLODs")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numAllowedRootLODs' offset.");
		}

		// [offset] studiohdr_t::numflexcontrollerui
		if ((this.numflexcontrollerui = gamedata.GetOffset("studiohdr_t::numflexcontrollerui")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::numflexcontrollerui' offset.");
		}

		// [offset] studiohdr_t::flexcontrolleruiindex
		if ((this.flexcontrolleruiindex = gamedata.GetOffset("studiohdr_t::flexcontrolleruiindex")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::flexcontrolleruiindex' offset.");
		}

		// [offset] studiohdr_t::flVertAnimFixedPointScale
		if ((this.flVertAnimFixedPointScale = gamedata.GetOffset("studiohdr_t::flVertAnimFixedPointScale")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::flVertAnimFixedPointScale' offset.");
		}

		// [offset] studiohdr_t::surfacepropLookup
		if ((this.surfacepropLookup = gamedata.GetOffset("studiohdr_t::surfacepropLookup")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::surfacepropLookup' offset.");
		}

		// [offset] studiohdr_t::studiohdr2index
		if ((this.studiohdr2index = gamedata.GetOffset("studiohdr_t::studiohdr2index")) == STUDIOHDR_INVALID_OFFSET)
		{
			SetFailState("Failed to get 'studiohdr_t::studiohdr2index' offset.");
		}

		// [sizeof] studiohdr_t
		if ((this.size = gamedata.GetOffset("sizeof::studiohdr_t")) == -1)
		{
		    SetFailState("Failed to get 'studiohdr_t' sizeof.");
		}
	}
}

enum struct mstudiobone_t
{
	int size;
	int sznameindex;
	int parent;
	int bonecontroller;
	int pos;
	int quat;
	int rot;
	int posscale;
	int rotscale;
	int poseToBone;
	int qAlignment;
	int flags;
	int proctype;
	int procindex;
	int physicsbone;
	int surfacepropidx;
	int contents;
	int surfacepropLookup;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudiobone_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudiobone_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::sznameindex' offset.");
		}

		// [offset] mstudiobone_t::parent
		if ((this.parent = gamedata.GetOffset("mstudiobone_t::parent")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::parent' offset.");
		}

		// [offset] mstudiobone_t::bonecontroller
		if ((this.bonecontroller = gamedata.GetOffset("mstudiobone_t::bonecontroller")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::bonecontroller' offset.");
		}

		// [offset] mstudiobone_t::pos
		if ((this.pos = gamedata.GetOffset("mstudiobone_t::pos")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::pos' offset.");
		}

		// [offset] mstudiobone_t::quat
		if ((this.quat = gamedata.GetOffset("mstudiobone_t::quat")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::quat' offset.");
		}

		// [offset] mstudiobone_t::rot
		if ((this.rot = gamedata.GetOffset("mstudiobone_t::rot")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::rot' offset.");
		}

		// [offset] mstudiobone_t::posscale
		if ((this.posscale = gamedata.GetOffset("mstudiobone_t::posscale")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::posscale' offset.");
		}

		// [offset] mstudiobone_t::rotscale
		if ((this.rotscale = gamedata.GetOffset("mstudiobone_t::rotscale")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::rotscale' offset.");
		}

		// [offset] mstudiobone_t::poseToBone
		if ((this.poseToBone = gamedata.GetOffset("mstudiobone_t::poseToBone")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::poseToBone' offset.");
		}

		// [offset] mstudiobone_t::qAlignment
		if ((this.qAlignment = gamedata.GetOffset("mstudiobone_t::qAlignment")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::qAlignment' offset.");
		}

		// [offset] mstudiobone_t::flags
		if ((this.flags = gamedata.GetOffset("mstudiobone_t::flags")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::flags' offset.");
		}

		// [offset] mstudiobone_t::proctype
		if ((this.proctype = gamedata.GetOffset("mstudiobone_t::proctype")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::proctype' offset.");
		}

		// [offset] mstudiobone_t::procindex
		if ((this.procindex = gamedata.GetOffset("mstudiobone_t::procindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::procindex' offset.");
		}

		// [offset] mstudiobone_t::physicsbone
		if ((this.physicsbone = gamedata.GetOffset("mstudiobone_t::physicsbone")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::physicsbone' offset.");
		}

		// [offset] mstudiobone_t::surfacepropidx
		if ((this.surfacepropidx = gamedata.GetOffset("mstudiobone_t::surfacepropidx")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::surfacepropidx' offset.");
		}

		// [offset] mstudiobone_t::contents
		if ((this.contents = gamedata.GetOffset("mstudiobone_t::contents")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::contents' offset.");
		}

		// [offset] mstudiobone_t::surfacepropLookup
		if ((this.surfacepropLookup = gamedata.GetOffset("mstudiobone_t::surfacepropLookup")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobone_t::surfacepropLookup' offset.");
		}

		// [sizeof] mstudiobone_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudiobone_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudiobone_t' sizeof.");
		}
	}
}

enum struct mstudiobonecontroller_t
{
	int size;
	int bone;
	int type;
	int start;
	int end;
	int rest;
	int inputfield;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudiobonecontroller_t::bone
		if ((this.bone = gamedata.GetOffset("mstudiobonecontroller_t::bone")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobonecontroller_t::bone' offset.");
		}

		// [offset] mstudiobonecontroller_t::type
		if ((this.type = gamedata.GetOffset("mstudiobonecontroller_t::type")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobonecontroller_t::type' offset.");
		}

		// [offset] mstudiobonecontroller_t::start
		if ((this.start = gamedata.GetOffset("mstudiobonecontroller_t::start")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobonecontroller_t::start' offset.");
		}

		// [offset] mstudiobonecontroller_t::end
		if ((this.end = gamedata.GetOffset("mstudiobonecontroller_t::end")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobonecontroller_t::end' offset.");
		}

		// [offset] mstudiobonecontroller_t::rest
		if ((this.rest = gamedata.GetOffset("mstudiobonecontroller_t::rest")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobonecontroller_t::rest' offset.");
		}

		// [offset] mstudiobonecontroller_t::inputfield
		if ((this.inputfield = gamedata.GetOffset("mstudiobonecontroller_t::inputfield")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobonecontroller_t::inputfield' offset.");
		}

		// [sizeof] mstudiobonecontroller_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudiobonecontroller_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudiobonecontroller_t' sizeof.");
		}
	}
}

enum struct mstudiohitboxset_t
{
	int size;
	int sznameindex;
	int numhitboxes;
	int hitboxindex;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudiohitboxset_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudiohitboxset_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiohitboxset_t::sznameindex' offset.");
		}

		// [offset] mstudiohitboxset_t::numhitboxes
		if ((this.numhitboxes = gamedata.GetOffset("mstudiohitboxset_t::numhitboxes")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiohitboxset_t::numhitboxes' offset.");
		}

		// [offset] mstudiohitboxset_t::hitboxindex
		if ((this.hitboxindex = gamedata.GetOffset("mstudiohitboxset_t::hitboxindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiohitboxset_t::hitboxindex' offset.");
		}

		// [sizeof] mstudiohitboxset_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudiohitboxset_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudiohitboxset_t' sizeof.");
		}
	}
}

enum struct mstudiobbox_t
{
	int size;
	int bone;
	int group;
	int bbmin;
	int bbmax;
	int szhitboxnameindex;
	int angOffsetOrientation;
	int flCapsuleRadius;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudiobbox_t::bone
		if ((this.bone = gamedata.GetOffset("mstudiobbox_t::bone")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobbox_t::bone' offset.");
		}

		// [offset] mstudiobbox_t::group
		if ((this.group = gamedata.GetOffset("mstudiobbox_t::group")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobbox_t::group' offset.");
		}

		// [offset] mstudiobbox_t::bbmin
		if ((this.bbmin = gamedata.GetOffset("mstudiobbox_t::bbmin")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobbox_t::bbmin' offset.");
		}

		// [offset] mstudiobbox_t::bbmax
		if ((this.bbmax = gamedata.GetOffset("mstudiobbox_t::bbmax")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobbox_t::bbmax' offset.");
		}

		// [offset] mstudiobbox_t::szhitboxnameindex
		if ((this.szhitboxnameindex = gamedata.GetOffset("mstudiobbox_t::szhitboxnameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobbox_t::szhitboxnameindex' offset.");
		}

		// [offset] mstudiobbox_t::angOffsetOrientation
		if ((this.angOffsetOrientation = gamedata.GetOffset("mstudiobbox_t::angOffsetOrientation")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobbox_t::angOffsetOrientation' offset.");
		}

		// [offset] mstudiobbox_t::flCapsuleRadius
		if ((this.flCapsuleRadius = gamedata.GetOffset("mstudiobbox_t::flCapsuleRadius")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobbox_t::flCapsuleRadius' offset.");
		}

		// [sizeof] mstudiobbox_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudiobbox_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudiobbox_t' sizeof.");
		}
	}
}

enum struct mstudioanimdesc_t
{
	int size;
	int baseptr;
	int sznameindex;
	int fps;
	int flags;
	int numframes;
	int nummovements;
	int movementindex;
	int ikrulezeroframeindex;
	int animblock;
	int animindex;
	int numikrules;
	int ikruleindex;
	int animblockikruleindex;
	int numlocalhierarchy;
	int localhierarchyindex;
	int sectionindex;
	int sectionframes;
	int zeroframespan;
	int zeroframecount;
	int zeroframeindex;
	int zeroframestalltime;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioanimdesc_t::baseptr
		if ((this.baseptr = gamedata.GetOffset("mstudioanimdesc_t::baseptr")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::baseptr' offset.");
		}

		// [offset] mstudioanimdesc_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudioanimdesc_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::sznameindex' offset.");
		}

		// [offset] mstudioanimdesc_t::fps
		if ((this.fps = gamedata.GetOffset("mstudioanimdesc_t::fps")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::fps' offset.");
		}

		// [offset] mstudioanimdesc_t::flags
		if ((this.flags = gamedata.GetOffset("mstudioanimdesc_t::flags")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::flags' offset.");
		}

		// [offset] mstudioanimdesc_t::numframes
		if ((this.numframes = gamedata.GetOffset("mstudioanimdesc_t::numframes")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::numframes' offset.");
		}

		// [offset] mstudioanimdesc_t::nummovements
		if ((this.nummovements = gamedata.GetOffset("mstudioanimdesc_t::nummovements")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::nummovements' offset.");
		}

		// [offset] mstudioanimdesc_t::movementindex
		if ((this.movementindex = gamedata.GetOffset("mstudioanimdesc_t::movementindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::movementindex' offset.");
		}

		// [offset] mstudioanimdesc_t::ikrulezeroframeindex
		if ((this.ikrulezeroframeindex = gamedata.GetOffset("mstudioanimdesc_t::ikrulezeroframeindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::ikrulezeroframeindex' offset.");
		}

		// [offset] mstudioanimdesc_t::animblock
		if ((this.animblock = gamedata.GetOffset("mstudioanimdesc_t::animblock")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::animblock' offset.");
		}

		// [offset] mstudioanimdesc_t::animindex
		if ((this.animindex = gamedata.GetOffset("mstudioanimdesc_t::animindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::animindex' offset.");
		}

		// [offset] mstudioanimdesc_t::numikrules
		if ((this.numikrules = gamedata.GetOffset("mstudioanimdesc_t::numikrules")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::numikrules' offset.");
		}

		// [offset] mstudioanimdesc_t::ikruleindex
		if ((this.ikruleindex = gamedata.GetOffset("mstudioanimdesc_t::ikruleindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::ikruleindex' offset.");
		}

		// [offset] mstudioanimdesc_t::animblockikruleindex
		if ((this.animblockikruleindex = gamedata.GetOffset("mstudioanimdesc_t::animblockikruleindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::animblockikruleindex' offset.");
		}

		// [offset] mstudioanimdesc_t::numlocalhierarchy
		if ((this.numlocalhierarchy = gamedata.GetOffset("mstudioanimdesc_t::numlocalhierarchy")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::numlocalhierarchy' offset.");
		}

		// [offset] mstudioanimdesc_t::localhierarchyindex
		if ((this.localhierarchyindex = gamedata.GetOffset("mstudioanimdesc_t::localhierarchyindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::localhierarchyindex' offset.");
		}

		// [offset] mstudioanimdesc_t::sectionindex
		if ((this.sectionindex = gamedata.GetOffset("mstudioanimdesc_t::sectionindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::sectionindex' offset.");
		}

		// [offset] mstudioanimdesc_t::sectionframes
		if ((this.sectionframes = gamedata.GetOffset("mstudioanimdesc_t::sectionframes")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::sectionframes' offset.");
		}

		// [offset] mstudioanimdesc_t::zeroframespan
		if ((this.zeroframespan = gamedata.GetOffset("mstudioanimdesc_t::zeroframespan")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::zeroframespan' offset.");
		}

		// [offset] mstudioanimdesc_t::zeroframecount
		if ((this.zeroframecount = gamedata.GetOffset("mstudioanimdesc_t::zeroframecount")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::zeroframecount' offset.");
		}

		// [offset] mstudioanimdesc_t::zeroframeindex
		if ((this.zeroframeindex = gamedata.GetOffset("mstudioanimdesc_t::zeroframeindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::zeroframeindex' offset.");
		}

		// [offset] mstudioanimdesc_t::zeroframestalltime
		if ((this.zeroframestalltime = gamedata.GetOffset("mstudioanimdesc_t::zeroframestalltime")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t::zeroframestalltime' offset.");
		}

		// [sizeof] mstudioanimdesc_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioanimdesc_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioanimdesc_t' sizeof.");
		}
	}
}

enum struct mstudioiklock_t
{
	int size;
	int chain;
	int flPosWeight;
	int flLocalQWeight;
	int flags;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioiklock_t::chain
		if ((this.chain = gamedata.GetOffset("mstudioiklock_t::chain")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioiklock_t::chain' offset.");
		}

		// [offset] mstudioiklock_t::flPosWeight
		if ((this.flPosWeight = gamedata.GetOffset("mstudioiklock_t::flPosWeight")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioiklock_t::flPosWeight' offset.");
		}

		// [offset] mstudioiklock_t::flLocalQWeight
		if ((this.flLocalQWeight = gamedata.GetOffset("mstudioiklock_t::flLocalQWeight")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioiklock_t::flLocalQWeight' offset.");
		}

		// [offset] mstudioiklock_t::flags
		if ((this.flags = gamedata.GetOffset("mstudioiklock_t::flags")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioiklock_t::flags' offset.");
		}

		// [sizeof] mstudioiklock_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioiklock_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioiklock_t' sizeof.");
		}
	}
}

enum struct mstudioseqdesc_t
{
	int size;
	int baseptr;
	int szlabelindex;
	int szactivitynameindex;
	int flags;
	int activity;
	int actweight;
	int numevents;
	int eventindex;
	int bbmin;
	int bbmax;
	int numblends;
	int animindexindex;
	int movementindex;
	int groupsize;
	int paramindex;
	int paramstart;
	int paramend;
	int paramparent;
	int fadeintime;
	int fadeouttime;
	int localentrynode;
	int localexitnode;
	int nodeflags;
	int entryphase;
	int exitphase;
	int lastframe;
	int nextseq;
	int pose;
	int numikrules;
	int numautolayers;
	int autolayerindex;
	int weightlistindex;
	int posekeyindex;
	int numiklocks;
	int iklockindex;
	int keyvalueindex;
	int keyvaluesize;
	int cycleposeindex;
	int activitymodifierindex;
	int numactivitymodifiers;
	int animtagindex;
	int numanimtags;
	int rootDriverIndex;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioseqdesc_t::baseptr
		if ((this.baseptr = gamedata.GetOffset("mstudioseqdesc_t::baseptr")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::baseptr' offset.");
		}

		// [offset] mstudioseqdesc_t::szlabelindex
		if ((this.szlabelindex = gamedata.GetOffset("mstudioseqdesc_t::szlabelindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::szlabelindex' offset.");
		}

		// [offset] mstudioseqdesc_t::szactivitynameindex
		if ((this.szactivitynameindex = gamedata.GetOffset("mstudioseqdesc_t::szactivitynameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::szactivitynameindex' offset.");
		}

		// [offset] mstudioseqdesc_t::flags
		if ((this.flags = gamedata.GetOffset("mstudioseqdesc_t::flags")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::flags' offset.");
		}

		// [offset] mstudioseqdesc_t::activity
		if ((this.activity = gamedata.GetOffset("mstudioseqdesc_t::activity")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::activity' offset.");
		}

		// [offset] mstudioseqdesc_t::actweight
		if ((this.actweight = gamedata.GetOffset("mstudioseqdesc_t::actweight")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::actweight' offset.");
		}

		// [offset] mstudioseqdesc_t::numevents
		if ((this.numevents = gamedata.GetOffset("mstudioseqdesc_t::numevents")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::numevents' offset.");
		}

		// [offset] mstudioseqdesc_t::eventindex
		if ((this.eventindex = gamedata.GetOffset("mstudioseqdesc_t::eventindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::eventindex' offset.");
		}

		// [offset] mstudioseqdesc_t::bbmin
		if ((this.bbmin = gamedata.GetOffset("mstudioseqdesc_t::bbmin")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::bbmin' offset.");
		}

		// [offset] mstudioseqdesc_t::bbmax
		if ((this.bbmax = gamedata.GetOffset("mstudioseqdesc_t::bbmax")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::bbmax' offset.");
		}

		// [offset] mstudioseqdesc_t::numblends
		if ((this.numblends = gamedata.GetOffset("mstudioseqdesc_t::numblends")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::numblends' offset.");
		}

		// [offset] mstudioseqdesc_t::animindexindex
		if ((this.animindexindex = gamedata.GetOffset("mstudioseqdesc_t::animindexindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::animindexindex' offset.");
		}

		// [offset] mstudioseqdesc_t::movementindex
		if ((this.movementindex = gamedata.GetOffset("mstudioseqdesc_t::movementindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::movementindex' offset.");
		}

		// [offset] mstudioseqdesc_t::groupsize
		if ((this.groupsize = gamedata.GetOffset("mstudioseqdesc_t::groupsize")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::groupsize' offset.");
		}

		// [offset] mstudioseqdesc_t::paramindex
		if ((this.paramindex = gamedata.GetOffset("mstudioseqdesc_t::paramindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::paramindex' offset.");
		}

		// [offset] mstudioseqdesc_t::paramstart
		if ((this.paramstart = gamedata.GetOffset("mstudioseqdesc_t::paramstart")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::paramstart' offset.");
		}

		// [offset] mstudioseqdesc_t::paramend
		if ((this.paramend = gamedata.GetOffset("mstudioseqdesc_t::paramend")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::paramend' offset.");
		}

		// [offset] mstudioseqdesc_t::paramparent
		if ((this.paramparent = gamedata.GetOffset("mstudioseqdesc_t::paramparent")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::paramparent' offset.");
		}

		// [offset] mstudioseqdesc_t::fadeintime
		if ((this.fadeintime = gamedata.GetOffset("mstudioseqdesc_t::fadeintime")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::fadeintime' offset.");
		}

		// [offset] mstudioseqdesc_t::fadeouttime
		if ((this.fadeouttime = gamedata.GetOffset("mstudioseqdesc_t::fadeouttime")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::fadeouttime' offset.");
		}

		// [offset] mstudioseqdesc_t::localentrynode
		if ((this.localentrynode = gamedata.GetOffset("mstudioseqdesc_t::localentrynode")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::localentrynode' offset.");
		}

		// [offset] mstudioseqdesc_t::localexitnode
		if ((this.localexitnode = gamedata.GetOffset("mstudioseqdesc_t::localexitnode")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::localexitnode' offset.");
		}

		// [offset] mstudioseqdesc_t::nodeflags
		if ((this.nodeflags = gamedata.GetOffset("mstudioseqdesc_t::nodeflags")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::nodeflags' offset.");
		}

		// [offset] mstudioseqdesc_t::entryphase
		if ((this.entryphase = gamedata.GetOffset("mstudioseqdesc_t::entryphase")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::entryphase' offset.");
		}

		// [offset] mstudioseqdesc_t::exitphase
		if ((this.exitphase = gamedata.GetOffset("mstudioseqdesc_t::exitphase")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::exitphase' offset.");
		}

		// [offset] mstudioseqdesc_t::lastframe
		if ((this.lastframe = gamedata.GetOffset("mstudioseqdesc_t::lastframe")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::lastframe' offset.");
		}

		// [offset] mstudioseqdesc_t::nextseq
		if ((this.nextseq = gamedata.GetOffset("mstudioseqdesc_t::nextseq")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::nextseq' offset.");
		}

		// [offset] mstudioseqdesc_t::pose
		if ((this.pose = gamedata.GetOffset("mstudioseqdesc_t::pose")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::pose' offset.");
		}

		// [offset] mstudioseqdesc_t::numikrules
		if ((this.numikrules = gamedata.GetOffset("mstudioseqdesc_t::numikrules")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::numikrules' offset.");
		}

		// [offset] mstudioseqdesc_t::numautolayers
		if ((this.numautolayers = gamedata.GetOffset("mstudioseqdesc_t::numautolayers")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::numautolayers' offset.");
		}

		// [offset] mstudioseqdesc_t::autolayerindex
		if ((this.autolayerindex = gamedata.GetOffset("mstudioseqdesc_t::autolayerindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::autolayerindex' offset.");
		}

		// [offset] mstudioseqdesc_t::weightlistindex
		if ((this.weightlistindex = gamedata.GetOffset("mstudioseqdesc_t::weightlistindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::weightlistindex' offset.");
		}

		// [offset] mstudioseqdesc_t::posekeyindex
		if ((this.posekeyindex = gamedata.GetOffset("mstudioseqdesc_t::posekeyindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::posekeyindex' offset.");
		}

		// [offset] mstudioseqdesc_t::numiklocks
		if ((this.numiklocks = gamedata.GetOffset("mstudioseqdesc_t::numiklocks")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::numiklocks' offset.");
		}

		// [offset] mstudioseqdesc_t::iklockindex
		if ((this.iklockindex = gamedata.GetOffset("mstudioseqdesc_t::iklockindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::iklockindex' offset.");
		}

		// [offset] mstudioseqdesc_t::keyvalueindex
		if ((this.keyvalueindex = gamedata.GetOffset("mstudioseqdesc_t::keyvalueindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::keyvalueindex' offset.");
		}

		// [offset] mstudioseqdesc_t::keyvaluesize
		if ((this.keyvaluesize = gamedata.GetOffset("mstudioseqdesc_t::keyvaluesize")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::keyvaluesize' offset.");
		}

		// [offset] mstudioseqdesc_t::cycleposeindex
		if ((this.cycleposeindex = gamedata.GetOffset("mstudioseqdesc_t::cycleposeindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::cycleposeindex' offset.");
		}

		// [offset] mstudioseqdesc_t::activitymodifierindex
		if ((this.activitymodifierindex = gamedata.GetOffset("mstudioseqdesc_t::activitymodifierindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::activitymodifierindex' offset.");
		}

		// [offset] mstudioseqdesc_t::numactivitymodifiers
		if ((this.numactivitymodifiers = gamedata.GetOffset("mstudioseqdesc_t::numactivitymodifiers")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::numactivitymodifiers' offset.");
		}

		// [offset] mstudioseqdesc_t::animtagindex
		if ((this.animtagindex = gamedata.GetOffset("mstudioseqdesc_t::animtagindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::animtagindex' offset.");
		}

		// [offset] mstudioseqdesc_t::numanimtags
		if ((this.numanimtags = gamedata.GetOffset("mstudioseqdesc_t::numanimtags")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::numanimtags' offset.");
		}

		// [offset] mstudioseqdesc_t::rootDriverIndex
		if ((this.rootDriverIndex = gamedata.GetOffset("mstudioseqdesc_t::rootDriverIndex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t::rootDriverIndex' offset.");
		}

		// [sizeof] mstudioseqdesc_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioseqdesc_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioseqdesc_t' sizeof.");
		}
	}
}

enum struct mstudiobodyparts_t
{
	int size;
	int sznameindex;
	int nummodels;
	int base;
	int modelindex;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudiobodyparts_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudiobodyparts_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobodyparts_t::sznameindex' offset.");
		}

		// [offset] mstudiobodyparts_t::nummodels
		if ((this.nummodels = gamedata.GetOffset("mstudiobodyparts_t::nummodels")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobodyparts_t::nummodels' offset.");
		}

		// [offset] mstudiobodyparts_t::base
		if ((this.base = gamedata.GetOffset("mstudiobodyparts_t::base")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobodyparts_t::base' offset.");
		}

		// [offset] mstudiobodyparts_t::modelindex
		if ((this.modelindex = gamedata.GetOffset("mstudiobodyparts_t::modelindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiobodyparts_t::modelindex' offset.");
		}

		// [sizeof] mstudiobodyparts_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudiobodyparts_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudiobodyparts_t' sizeof.");
		}
	}
}

enum struct mstudioattachment_t
{
	int size;
	int sznameindex;
	int flags;
	int localbone;
	int local;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioattachment_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudioattachment_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioattachment_t::sznameindex' offset.");
		}

		// [offset] mstudioattachment_t::flags
		if ((this.flags = gamedata.GetOffset("mstudioattachment_t::flags")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioattachment_t::flags' offset.");
		}

		// [offset] mstudioattachment_t::localbone
		if ((this.localbone = gamedata.GetOffset("mstudioattachment_t::localbone")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioattachment_t::localbone' offset.");
		}

		// [offset] mstudioattachment_t::local
		if ((this.local = gamedata.GetOffset("mstudioattachment_t::local")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioattachment_t::local' offset.");
		}

		// [sizeof] mstudioattachment_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioattachment_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioattachment_t' sizeof.");
		}
	}
}

enum struct mstudioflexdesc_t
{
	int size;
	int szFACSindex;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioflexdesc_t::szFACSindex
		if ((this.szFACSindex = gamedata.GetOffset("mstudioflexdesc_t::szFACSindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexdesc_t::szFACSindex' offset.");
		}

		// [sizeof] mstudioflexdesc_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioflexdesc_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioflexdesc_t' sizeof.");
		}
	}
}

enum struct mstudioflexcontroller_t
{
	int size;
	int sztypeindex;
	int sznameindex;
	int localToGlobal;
	int min;
	int max;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioflexcontroller_t::sztypeindex
		if ((this.sztypeindex = gamedata.GetOffset("mstudioflexcontroller_t::sztypeindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexcontroller_t::sztypeindex' offset.");
		}

		// [offset] mstudioflexcontroller_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudioflexcontroller_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexcontroller_t::sznameindex' offset.");
		}

		// [offset] mstudioflexcontroller_t::localToGlobal
		if ((this.localToGlobal = gamedata.GetOffset("mstudioflexcontroller_t::localToGlobal")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexcontroller_t::localToGlobal' offset.");
		}

		// [offset] mstudioflexcontroller_t::min
		if ((this.min = gamedata.GetOffset("mstudioflexcontroller_t::min")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexcontroller_t::min' offset.");
		}

		// [offset] mstudioflexcontroller_t::max
		if ((this.max = gamedata.GetOffset("mstudioflexcontroller_t::max")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexcontroller_t::max' offset.");
		}

		// [sizeof] mstudioflexcontroller_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioflexcontroller_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioflexcontroller_t' sizeof.");
		}
	}
}

enum struct mstudioflexrule_t
{
	int size;
	int flex;
	int numops;
	int opindex;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioflexrule_t::flex
		if ((this.flex = gamedata.GetOffset("mstudioflexrule_t::flex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexrule_t::flex' offset.");
		}

		// [offset] mstudioflexrule_t::numops
		if ((this.numops = gamedata.GetOffset("mstudioflexrule_t::numops")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexrule_t::numops' offset.");
		}

		// [offset] mstudioflexrule_t::opindex
		if ((this.opindex = gamedata.GetOffset("mstudioflexrule_t::opindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexrule_t::opindex' offset.");
		}

		// [sizeof] mstudioflexrule_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioflexrule_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioflexrule_t' sizeof.");
		}
	}
}

enum struct mstudioikchain_t
{
	int size;
	int sznameindex;
	int linktype;
	int numlinks;
	int linkindex;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioikchain_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudioikchain_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioikchain_t::sznameindex' offset.");
		}

		// [offset] mstudioikchain_t::linktype
		if ((this.linktype = gamedata.GetOffset("mstudioikchain_t::linktype")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioikchain_t::linktype' offset.");
		}

		// [offset] mstudioikchain_t::numlinks
		if ((this.numlinks = gamedata.GetOffset("mstudioikchain_t::numlinks")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioikchain_t::numlinks' offset.");
		}

		// [offset] mstudioikchain_t::linkindex
		if ((this.linkindex = gamedata.GetOffset("mstudioikchain_t::linkindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioikchain_t::linkindex' offset.");
		}

		// [sizeof] mstudioikchain_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioikchain_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioikchain_t' sizeof.");
		}
	}
}

enum struct mstudiomouth_t
{
	int size;
	int bone;
	int _forward;
	int flexdesc;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudiomouth_t::bone
		if ((this.bone = gamedata.GetOffset("mstudiomouth_t::bone")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiomouth_t::bone' offset.");
		}

		// [offset] mstudiomouth_t::forward
		if ((this._forward = gamedata.GetOffset("mstudiomouth_t::forward")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiomouth_t::forward' offset.");
		}

		// [offset] mstudiomouth_t::flexdesc
		if ((this.flexdesc = gamedata.GetOffset("mstudiomouth_t::flexdesc")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiomouth_t::flexdesc' offset.");
		}

		// [sizeof] mstudiomouth_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudiomouth_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudiomouth_t' sizeof.");
		}
	}
}

enum struct mstudioposeparamdesc_t
{
	int size;
	int sznameindex;
	int flags;
	int start;
	int end;
	int loop;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioposeparamdesc_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudioposeparamdesc_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioposeparamdesc_t::sznameindex' offset.");
		}

		// [offset] mstudioposeparamdesc_t::flags
		if ((this.flags = gamedata.GetOffset("mstudioposeparamdesc_t::flags")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioposeparamdesc_t::flags' offset.");
		}

		// [offset] mstudioposeparamdesc_t::start
		if ((this.start = gamedata.GetOffset("mstudioposeparamdesc_t::start")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioposeparamdesc_t::start' offset.");
		}

		// [offset] mstudioposeparamdesc_t::end
		if ((this.end = gamedata.GetOffset("mstudioposeparamdesc_t::end")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioposeparamdesc_t::end' offset.");
		}

		// [offset] mstudioposeparamdesc_t::loop
		if ((this.loop = gamedata.GetOffset("mstudioposeparamdesc_t::loop")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioposeparamdesc_t::loop' offset.");
		}

		// [sizeof] mstudioposeparamdesc_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioposeparamdesc_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioposeparamdesc_t' sizeof.");
		}
	}
}

enum struct mstudiomodelgroup_t
{
	int size;
	int szlabelindex;
	int sznameindex;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudiomodelgroup_t::szlabelindex
		if ((this.szlabelindex = gamedata.GetOffset("mstudiomodelgroup_t::szlabelindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiomodelgroup_t::szlabelindex' offset.");
		}

		// [offset] mstudiomodelgroup_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudiomodelgroup_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiomodelgroup_t::sznameindex' offset.");
		}

		// [sizeof] mstudiomodelgroup_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudiomodelgroup_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudiomodelgroup_t' sizeof.");
		}
	}
}

enum struct mstudioanimblock_t
{
	int size;
	int datastart;
	int dataend;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioanimblock_t::datastart
		if ((this.datastart = gamedata.GetOffset("mstudioanimblock_t::datastart")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimblock_t::datastart' offset.");
		}

		// [offset] mstudioanimblock_t::dataend
		if ((this.dataend = gamedata.GetOffset("mstudioanimblock_t::dataend")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioanimblock_t::dataend' offset.");
		}

		// [sizeof] mstudioanimblock_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioanimblock_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioanimblock_t' sizeof.");
		}
	}
}

enum struct mstudioflexcontrollerui_t
{
	int size;
	int sznameindex;
	int szindex0;
	int szindex1;
	int szindex2;
	int remaptype;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudioflexcontrollerui_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudioflexcontrollerui_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexcontrollerui_t::sznameindex' offset.");
		}

		// [offset] mstudioflexcontrollerui_t::szindex0
		if ((this.szindex0 = gamedata.GetOffset("mstudioflexcontrollerui_t::szindex0")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexcontrollerui_t::szindex0' offset.");
		}

		// [offset] mstudioflexcontrollerui_t::szindex1
		if ((this.szindex1 = gamedata.GetOffset("mstudioflexcontrollerui_t::szindex1")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexcontrollerui_t::szindex1' offset.");
		}

		// [offset] mstudioflexcontrollerui_t::szindex2
		if ((this.szindex2 = gamedata.GetOffset("mstudioflexcontrollerui_t::szindex2")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexcontrollerui_t::szindex2' offset.");
		}

		// [offset] mstudioflexcontrollerui_t::remaptype
		if ((this.remaptype = gamedata.GetOffset("mstudioflexcontrollerui_t::remaptype")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudioflexcontrollerui_t::remaptype' offset.");
		}

		// [sizeof] mstudioflexcontrollerui_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudioflexcontrollerui_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudioflexcontrollerui_t' sizeof.");
		}
	}
}

enum struct mstudiotexture_t
{
	int size;
	int sznameindex;
	int flags;

	void LoadOffsets(GameData gamedata)
	{
		// [offset] mstudiotexture_t::sznameindex
		if ((this.sznameindex = gamedata.GetOffset("mstudiotexture_t::sznameindex")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiotexture_t::sznameindex' offset.");
		}

		// [offset] mstudiotexture_t::flags
		if ((this.flags = gamedata.GetOffset("mstudiotexture_t::flags")) == STUDIOHDR_INVALID_OFFSET)
		{
		    SetFailState("Failed to get 'mstudiotexture_t::flags' offset.");
		}

		// [sizeof] mstudiotexture_t
		if ((this.size = gamedata.GetOffset("sizeof::mstudiotexture_t")) == -1)
		{
		    SetFailState("Failed to get 'mstudiotexture_t' sizeof.");
		}
	}
}

// Hold all offsets
enum struct StudioHdrOffsets
{
	// StudioHdr
	studiohdr_t studiohdr_t;
	// Bone
	mstudiobone_t mstudiobone_t;
	// Bone Controller
	mstudiobonecontroller_t mstudiobonecontroller_t;
	// HitBox Set
	mstudiohitboxset_t mstudiohitboxset_t;
	// HitBox
	mstudiobbox_t mstudiobbox_t;
	// Animation
	mstudioanimdesc_t mstudioanimdesc_t;
	// IKLock
	mstudioiklock_t mstudioiklock_t;
	// Sequence
	mstudioseqdesc_t mstudioseqdesc_t;
	// BodyPart
	mstudiobodyparts_t mstudiobodyparts_t;
	// Attachment
	mstudioattachment_t mstudioattachment_t;
	// Flex
	mstudioflexdesc_t mstudioflexdesc_t;
	// Flex Controller
	mstudioflexcontroller_t mstudioflexcontroller_t;
	// Flex Rule
	mstudioflexrule_t mstudioflexrule_t;
	// IKChain
	mstudioikchain_t mstudioikchain_t;
	// Mouth
	mstudiomouth_t mstudiomouth_t;
	// Pose Parameter
	mstudioposeparamdesc_t mstudioposeparamdesc_t;
	// Include Model
	mstudiomodelgroup_t mstudiomodelgroup_t;
	// Animation Block
	mstudioanimblock_t mstudioanimblock_t;
	// Flex Controller UI
	mstudioflexcontrollerui_t mstudioflexcontrollerui_t;
	// Texture
	mstudiotexture_t mstudiotexture_t;

	void LoadOffsets(GameData gamedata)
	{
		this.studiohdr_t.LoadOffsets(gamedata);
		this.mstudiobone_t.LoadOffsets(gamedata);
		this.mstudiobonecontroller_t.LoadOffsets(gamedata);
		this.mstudiohitboxset_t.LoadOffsets(gamedata);
		this.mstudiobbox_t.LoadOffsets(gamedata);
		this.mstudioanimdesc_t.LoadOffsets(gamedata);
		this.mstudioiklock_t.LoadOffsets(gamedata);
		this.mstudioseqdesc_t.LoadOffsets(gamedata);
		this.mstudiobodyparts_t.LoadOffsets(gamedata);
		this.mstudioattachment_t.LoadOffsets(gamedata);
		this.mstudioflexdesc_t.LoadOffsets(gamedata);
		this.mstudioflexcontroller_t.LoadOffsets(gamedata);
		this.mstudioflexrule_t.LoadOffsets(gamedata);
		this.mstudioikchain_t.LoadOffsets(gamedata);
		this.mstudiomouth_t.LoadOffsets(gamedata);
		this.mstudioposeparamdesc_t.LoadOffsets(gamedata);
		this.mstudiomodelgroup_t.LoadOffsets(gamedata);
		this.mstudioanimblock_t.LoadOffsets(gamedata);
		this.mstudioflexcontrollerui_t.LoadOffsets(gamedata);
		this.mstudiotexture_t.LoadOffsets(gamedata);
	}
}

static StudioHdrOffsets g_Offsets;

// Methodmaps hold one 32-bit cell. Full addresses are interned separately.
// Repeated wrapping reuses an ID. The two handles live until plugin unload.
static ArrayList g_StudioHdrAddresses;
static StringMap g_StudioHdrAddressIds;

static int StudioHdr_RegisterAddress(Address address)
{
	if (address == Address_Null)
		return 0;
	if (g_StudioHdrAddresses == null)
	{
		g_StudioHdrAddresses = new ArrayList(2);
		g_StudioHdrAddressIds = new StringMap();
	}
	int parts[2];
	parts[0] = view_as<int>(address);
	parts[1] = view_as<int>(address >> 32);
	char key[17];
	FormatEx(key, sizeof(key), "%08x%08x", parts[1], parts[0]);
	int id;
	if (!g_StudioHdrAddressIds.GetValue(key, id))
	{
		id = g_StudioHdrAddresses.PushArray(parts, sizeof(parts)) + 1;
		g_StudioHdrAddressIds.SetValue(key, id);
	}
	return id;
}

methodmap StudioHdrAddressObject
{
	// Use obj.address instead of view_as<Address>(obj).
	property Address address
	{
		public get()
		{
			if (!this.valid)
				return Address_Null;
			int index = view_as<int>(this) - 1;
			// Get() returns any. Retagging any directly as int64 omits the
			// numeric conversion in spcomp 1.13.0.7387, causing a VM read
			// through the cell value. Establish an int type before widening.
			int highPart = g_StudioHdrAddresses.Get(index, 1);
			int lowPart = g_StudioHdrAddresses.Get(index, 0);
			Address high = highPart;
			Address low = lowPart;
			// Decimal int64 mask prevents sign extension of bit 31.
			return (high << 32) | (low & 4294967295);
		}
	}

	property bool valid
	{
		public get()
		{
			int id = view_as<int>(this);
			return g_StudioHdrAddresses != null && id > 0 && id <= g_StudioHdrAddresses.Length;
		}
	}

	// Wrap a borrowed address; this does not acquire a model-cache reference.
	// any preserves assignment to all derived methodmap types.
	public static any FromAddress(Address address)
	{
		return StudioHdr_RegisterAddress(address);
	}

	public void Validate()
	{
		if (!this.valid)
			ThrowError("Invalid StudioHdr object.");
	}

	public static any Invalid()
	{
		return 0;
	}
}

methodmap Bone < StudioHdrAddressObject
{
	public Bone(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudiobone_t.size) * index;
		return view_as<Bone>(StudioHdr_RegisterAddress(address));
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobone_t.sznameindex, NumberType_Int32);
		}
	}
	
	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}

	property int parent
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'parent' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobone_t.parent, NumberType_Int32);
		}
	}

	public void get_bonecontroller(int bonecontroller[6])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiobone_t.bonecontroller, bonecontroller, sizeof(bonecontroller));
	}

	public void get_pos(float pos[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiobone_t.pos, pos, sizeof(pos));
	}

	public void get_quat(float quat[4])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiobone_t.quat, quat, sizeof(quat));
	}

	public void get_rot(float rot[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiobone_t.rot, rot, sizeof(rot));
	}

	public void get_posscale(float posscale[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiobone_t.posscale, posscale, sizeof(posscale));
	}

	public void get_rotscale(float rotscale[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiobone_t.rotscale, rotscale, sizeof(rotscale));
	}
	
	public void get_poseToBone(float poseToBone[3][4])
	{
		this.Validate();
		
		for (int current_arr; current_arr < sizeof(poseToBone); current_arr++)
		{
			StudioHdr.LoadArrayFromAddress(
				// base + offset + offset of array: array index * (4 variables * 4 bytes)
				this.address + g_Offsets.mstudiobone_t.poseToBone + view_as<Address>(current_arr * (sizeof(poseToBone[]) * 4)),
				// store in the right array.
				poseToBone[current_arr],
				sizeof(poseToBone[])
			);
		}
	}

	public void get_qAlignment(float qAlignment[4])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiobone_t.qAlignment, qAlignment, sizeof(qAlignment));
	}

	property int flags
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flags' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobone_t.flags, NumberType_Int32);
		}
	}

	property int proctype
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'proctype' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobone_t.proctype, NumberType_Int32);
		}
	}

	property int procindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'procindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobone_t.procindex, NumberType_Int32);
		}
	}

	property int physicsbone
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'physicsbone' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobone_t.physicsbone, NumberType_Int32);
		}
	}

	property int surfacepropidx
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'surfacepropidx' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobone_t.surfacepropidx, NumberType_Int32);
		}
	}

	property int contents
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'contents' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobone_t.contents, NumberType_Int32);
		}
	}

	property int surfacepropLookup
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'surfacepropLookup' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobone_t.surfacepropLookup, NumberType_Int32);
		}
	}
}

methodmap BoneController < StudioHdrAddressObject
{
	public BoneController(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudiobonecontroller_t.size) * index;
		return view_as<BoneController>(StudioHdr_RegisterAddress(address));
	}

	property int bone
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'bone' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobonecontroller_t.bone, NumberType_Int32);
		}
	}

	property int type
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'type' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobonecontroller_t.type, NumberType_Int32);
		}
	}

	property float start
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'start' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudiobonecontroller_t.start, NumberType_Int32));
		}
	}

	property float end
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'end' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudiobonecontroller_t.end, NumberType_Int32));
		}
	}

	property int rest
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'rest' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobonecontroller_t.rest, NumberType_Int32);
		}
	}

	property int inputfield
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'inputfield' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobonecontroller_t.inputfield, NumberType_Int32);
		}
	}
}

methodmap HitBox < StudioHdrAddressObject
{
	public HitBox(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudiobbox_t.size) * index;
		return view_as<HitBox>(StudioHdr_RegisterAddress(address));
	}

	property int bone
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'bone' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobbox_t.bone, NumberType_Int32);
		}
	}

	property int group
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'group' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobbox_t.group, NumberType_Int32);
		}
	}

	public void get_bbmin(float bbmin[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiobbox_t.bbmin, bbmin, sizeof(bbmin));
	}

	public void get_bbmax(float bbmax[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiobbox_t.bbmax, bbmax, sizeof(bbmax));
	}

	property int szhitboxnameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'szhitboxnameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobbox_t.szhitboxnameindex, NumberType_Int32);
		}
	}

	public void get_angOffsetOrientation(float angOffsetOrientation[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiobbox_t.angOffsetOrientation, angOffsetOrientation, sizeof(angOffsetOrientation));
	}

	property float flCapsuleRadius
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flCapsuleRadius' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudiobbox_t.flCapsuleRadius, NumberType_Int32));
		}
	}
}

methodmap HitBoxSet < StudioHdrAddressObject
{
	public HitBoxSet(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudiohitboxset_t.size) * index;
		return view_as<HitBoxSet>(StudioHdr_RegisterAddress(address));
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiohitboxset_t.sznameindex, NumberType_Int32);
		}
	}
	
	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}

	property int numhitboxes
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numhitboxes' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiohitboxset_t.numhitboxes, NumberType_Int32);
		}
	}

	property int hitboxindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'hitboxindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiohitboxset_t.hitboxindex, NumberType_Int32);
		}
	}
	
	// Objects [Getters]

	public HitBox GetHitBox(int index)
	{
		this.Validate();

		if (0 <= index < this.numhitboxes)
		{
			return HitBox(this.address + view_as<Address>(this.hitboxindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}
}

methodmap Animation < StudioHdrAddressObject
{
	public Animation(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioanimdesc_t.size) * index;
		return view_as<Animation>(StudioHdr_RegisterAddress(address));
	}

	property int baseptr
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'baseptr' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.baseptr, NumberType_Int32);
		}
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.sznameindex, NumberType_Int32);
		}
	}

	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}

	property float fps
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'fps' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.fps, NumberType_Int32));
		}
	}

	property int flags
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flags' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.flags, NumberType_Int32);
		}
	}

	property int numframes
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numframes' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.numframes, NumberType_Int32);
		}
	}

	property int nummovements
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'nummovements' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.nummovements, NumberType_Int32);
		}
	}

	property int movementindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'movementindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.movementindex, NumberType_Int32);
		}
	}

	property int ikrulezeroframeindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'ikrulezeroframeindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.ikrulezeroframeindex, NumberType_Int32);
		}
	}

	property int animblock
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'animblock' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.animblock, NumberType_Int32);
		}
	}

	property int animindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'animindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.animindex, NumberType_Int32);
		}
	}

	property int numikrules
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numikrules' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.numikrules, NumberType_Int32);
		}
	}

	property int ikruleindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'ikruleindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.ikruleindex, NumberType_Int32);
		}
	}

	property int animblockikruleindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'animblockikruleindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.animblockikruleindex, NumberType_Int32);
		}
	}

	property int numlocalhierarchy
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numlocalhierarchy' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.numlocalhierarchy, NumberType_Int32);
		}
	}

	property int localhierarchyindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localhierarchyindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.localhierarchyindex, NumberType_Int32);
		}
	}

	property int sectionindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sectionindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.sectionindex, NumberType_Int32);
		}
	}

	property int sectionframes
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sectionframes' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.sectionframes, NumberType_Int32);
		}
	}

	property int zeroframespan
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'zeroframespan' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.zeroframespan, NumberType_Int16);
		}
	}

	property int zeroframecount
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'zeroframecount' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.zeroframecount, NumberType_Int16);
		}
	}

	property int zeroframeindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'zeroframeindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.zeroframeindex, NumberType_Int32);
		}
	}

	property float zeroframestalltime
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'zeroframestalltime' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioanimdesc_t.zeroframestalltime, NumberType_Int32));
		}
	}
}

methodmap IKLock < StudioHdrAddressObject
{
	public IKLock(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioiklock_t.size) * index;
		return view_as<IKLock>(StudioHdr_RegisterAddress(address));
	}

	property int chain
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'chain' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioiklock_t.chain, NumberType_Int32);
		}
	}

	property float flPosWeight
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flPosWeight' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioiklock_t.flPosWeight, NumberType_Int32));
		}
	}

	property float flLocalQWeight
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flLocalQWeight' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioiklock_t.flLocalQWeight, NumberType_Int32));
		}
	}

	property int flags
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flags' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioiklock_t.flags, NumberType_Int32);
		}
	}
}

methodmap Sequence < StudioHdrAddressObject
{
	public Sequence(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioseqdesc_t.size) * index;
		return view_as<Sequence>(StudioHdr_RegisterAddress(address));
	}

	property int baseptr
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'baseptr' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.baseptr, NumberType_Int32);
		}
	}

	property int szlabelindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'szlabelindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.szlabelindex, NumberType_Int32);
		}
	}

	public void GetLabelName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.szlabelindex), buffer, buffer_size);
	}

	property int szactivitynameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'szactivitynameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.szactivitynameindex, NumberType_Int32);
		}
	}

	public void GetActivityName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.szactivitynameindex), buffer, buffer_size);
	}

	property int flags
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flags' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.flags, NumberType_Int32);
		}
	}

	property int activity
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'activity' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.activity, NumberType_Int32);
		}
	}

	property int actweight
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'actweight' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.actweight, NumberType_Int32);
		}
	}

	property int numevents
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numevents' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.numevents, NumberType_Int32);
		}
	}

	property int eventindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'eventindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.eventindex, NumberType_Int32);
		}
	}

	public void get_bbmin(float bbmin[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudioseqdesc_t.bbmin, bbmin, sizeof(bbmin));
	}

	public void get_bbmax(float bbmax[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudioseqdesc_t.bbmax, bbmax, sizeof(bbmax));
	}

	property int numblends
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numblends' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.numblends, NumberType_Int32);
		}
	}

	property int animindexindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'animindexindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.animindexindex, NumberType_Int32);
		}
	}

	property int movementindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'movementindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.movementindex, NumberType_Int32);
		}
	}

	public void get_groupsize(int groupsize[2])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudioseqdesc_t.groupsize, groupsize, sizeof(groupsize));
	}

	public void get_paramindex(int paramindex[2])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudioseqdesc_t.paramindex, paramindex, sizeof(paramindex));
	}

	public void get_paramstart(float paramstart[2])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudioseqdesc_t.paramstart, paramstart, sizeof(paramstart));
	}

	public void get_paramend(float paramend[2])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudioseqdesc_t.paramend, paramend, sizeof(paramend));
	}

	property int paramparent
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'paramparent' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.paramparent, NumberType_Int32);
		}
	}

	property float fadeintime
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'fadeintime' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.fadeintime, NumberType_Int32));
		}
	}

	property float fadeouttime
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'fadeouttime' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.fadeouttime, NumberType_Int32));
		}
	}

	property int localentrynode
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localentrynode' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.localentrynode, NumberType_Int32);
		}
	}

	property int localexitnode
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localexitnode' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.localexitnode, NumberType_Int32);
		}
	}

	property int nodeflags
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'nodeflags' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.nodeflags, NumberType_Int32);
		}
	}

	property float entryphase
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'entryphase' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.entryphase, NumberType_Int32));
		}
	}

	property float exitphase
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'exitphase' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.exitphase, NumberType_Int32));
		}
	}

	property float lastframe
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'lastframe' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.lastframe, NumberType_Int32));
		}
	}

	property int nextseq
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'nextseq' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.nextseq, NumberType_Int32);
		}
	}

	property int pose
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'pose' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.pose, NumberType_Int32);
		}
	}

	property int numikrules
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numikrules' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.numikrules, NumberType_Int32);
		}
	}

	property int numautolayers
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numautolayers' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.numautolayers, NumberType_Int32);
		}
	}

	property int autolayerindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'autolayerindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.autolayerindex, NumberType_Int32);
		}
	}

	property int weightlistindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'weightlistindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.weightlistindex, NumberType_Int32);
		}
	}

	property int posekeyindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'posekeyindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.posekeyindex, NumberType_Int32);
		}
	}

	property int numiklocks
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numiklocks' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.numiklocks, NumberType_Int32);
		}
	}

	property int iklockindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'iklockindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.iklockindex, NumberType_Int32);
		}
	}

	property int keyvalueindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'keyvalueindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.keyvalueindex, NumberType_Int32);
		}
	}

	property int keyvaluesize
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'keyvaluesize' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.keyvaluesize, NumberType_Int32);
		}
	}

	property int cycleposeindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'cycleposeindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.cycleposeindex, NumberType_Int32);
		}
	}

	property int activitymodifierindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'activitymodifierindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.activitymodifierindex, NumberType_Int32);
		}
	}

	property int numactivitymodifiers
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numactivitymodifiers' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.numactivitymodifiers, NumberType_Int32);
		}
	}

	property int animtagindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'animtagindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.animtagindex, NumberType_Int32);
		}
	}

	property int numanimtags
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numanimtags' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.numanimtags, NumberType_Int32);
		}
	}

	property int rootDriverIndex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'rootDriverIndex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioseqdesc_t.rootDriverIndex, NumberType_Int32);
		}
	}

	public IKLock GetIKLock(int index)
	{
		this.Validate();

		if (0 <= index < this.numiklocks)
		{
			return IKLock(this.address + view_as<Address>(this.iklockindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}
}

methodmap BodyPart < StudioHdrAddressObject
{
	public BodyPart(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudiobodyparts_t.size) * index;
		return view_as<BodyPart>(StudioHdr_RegisterAddress(address));
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobodyparts_t.sznameindex, NumberType_Int32);
		}
	}

	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}

	property int nummodels
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'nummodels' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobodyparts_t.nummodels, NumberType_Int32);
		}
	}

	property int base
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'base' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobodyparts_t.base, NumberType_Int32);
		}
	}

	property int modelindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'modelindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiobodyparts_t.modelindex, NumberType_Int32);
		}
	}
}

methodmap Attachment < StudioHdrAddressObject
{
	public Attachment(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioattachment_t.size) * index;
		return view_as<Attachment>(StudioHdr_RegisterAddress(address));
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioattachment_t.sznameindex, NumberType_Int32);
		}
	}

	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}

	property int flags
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flags' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioattachment_t.flags, NumberType_Int32);
		}
	}

	property int localbone
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localbone' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioattachment_t.localbone, NumberType_Int32);
		}
	}

	public void get_local(float local[3][4])
	{
		this.Validate();
		
		for (int current_arr; current_arr < sizeof(local); current_arr++)
		{
			StudioHdr.LoadArrayFromAddress(
				// base + offset + offset of array: array index * (4 variables * 4 bytes)
				this.address + g_Offsets.mstudioattachment_t.local + view_as<Address>(current_arr * (sizeof(local[]) * 4)),
				// store in the right array.
				local[current_arr],
				sizeof(local[])
			);
		}
	}
}

methodmap Flex < StudioHdrAddressObject
{
	public Flex(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioflexdesc_t.size) * index;
		return view_as<Flex>(StudioHdr_RegisterAddress(address));
	}

	property int szFACSindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'szFACSindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexdesc_t.szFACSindex, NumberType_Int32);
		}
	}
}

methodmap FlexController < StudioHdrAddressObject
{
	public FlexController(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioflexcontroller_t.size) * index;
		return view_as<FlexController>(StudioHdr_RegisterAddress(address));
	}

	property int sztypeindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sztypeindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexcontroller_t.sztypeindex, NumberType_Int32);
		}
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexcontroller_t.sznameindex, NumberType_Int32);
		}
	}

	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}

	property int localToGlobal
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localToGlobal' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexcontroller_t.localToGlobal, NumberType_Int32);
		}
	}

	property float min
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'min' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioflexcontroller_t.min, NumberType_Int32));
		}
	}

	property float max
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'max' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioflexcontroller_t.max, NumberType_Int32));
		}
	}
}

methodmap FlexRule < StudioHdrAddressObject
{
	public FlexRule(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioflexrule_t.size) * index;
		return view_as<FlexRule>(StudioHdr_RegisterAddress(address));
	}

	property int flex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexrule_t.flex, NumberType_Int32);
		}
	}

	property int numops
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numops' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexrule_t.numops, NumberType_Int32);
		}
	}

	property int opindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'opindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexrule_t.opindex, NumberType_Int32);
		}
	}
}

methodmap IKChain < StudioHdrAddressObject
{
	public IKChain(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioikchain_t.size) * index;
		return view_as<IKChain>(StudioHdr_RegisterAddress(address));
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioikchain_t.sznameindex, NumberType_Int32);
		}
	}

	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}

	property int linktype
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'linktype' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioikchain_t.linktype, NumberType_Int32);
		}
	}

	property int numlinks
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numlinks' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioikchain_t.numlinks, NumberType_Int32);
		}
	}

	property int linkindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'linkindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioikchain_t.linkindex, NumberType_Int32);
		}
	}
}

methodmap Mouth < StudioHdrAddressObject
{
	public Mouth(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudiomouth_t.size) * index;
		return view_as<Mouth>(StudioHdr_RegisterAddress(address));
	}

	property int bone
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'bone' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiomouth_t.bone, NumberType_Int32);
		}
	}

	public void get_forward(float _forward[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.mstudiomouth_t._forward, _forward, sizeof(_forward));
	}

	property int flexdesc
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flexdesc' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiomouth_t.flexdesc, NumberType_Int32);
		}
	}

}

methodmap PoseParameter < StudioHdrAddressObject
{
	public PoseParameter(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioposeparamdesc_t.size) * index;
		return view_as<PoseParameter>(StudioHdr_RegisterAddress(address));
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioposeparamdesc_t.sznameindex, NumberType_Int32);
		}
	}

	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}

	property int flags
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flags' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioposeparamdesc_t.flags, NumberType_Int32);
		}
	}

	property float start
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'start' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioposeparamdesc_t.start, NumberType_Int32));
		}
	}

	property float end
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'end' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioposeparamdesc_t.end, NumberType_Int32));
		}
	}

	property float loop
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'loop' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.mstudioposeparamdesc_t.loop, NumberType_Int32));
		}
	}
}

methodmap IncludeModel < StudioHdrAddressObject
{
	public IncludeModel(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudiomodelgroup_t.size) * index;
		return view_as<IncludeModel>(StudioHdr_RegisterAddress(address));
	}

	property int szlabelindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'szlabelindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiomodelgroup_t.szlabelindex, NumberType_Int32);
		}
	}

	public void GetLabelName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.szlabelindex), buffer, buffer_size);
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiomodelgroup_t.sznameindex, NumberType_Int32);
		}
	}

	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}
}

methodmap AnimationBlock < StudioHdrAddressObject
{
	public AnimationBlock(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioanimblock_t.size) * index;
		return view_as<AnimationBlock>(StudioHdr_RegisterAddress(address));
	}

	property int datastart
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'datastart' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimblock_t.datastart, NumberType_Int32);
		}
	}

	property int dataend
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'dataend' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioanimblock_t.dataend, NumberType_Int32);
		}
	}

}

methodmap FlexControllerUI < StudioHdrAddressObject
{
	public FlexControllerUI(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudioflexcontrollerui_t.size) * index;
		return view_as<FlexControllerUI>(StudioHdr_RegisterAddress(address));
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexcontrollerui_t.sznameindex, NumberType_Int32);
		}
	}

	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}

	property int szindex0
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'szindex0' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexcontrollerui_t.szindex0, NumberType_Int32);
		}
	}

	property int szindex1
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'szindex1' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexcontrollerui_t.szindex1, NumberType_Int32);
		}
	}

	property int szindex2
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'szindex2' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexcontrollerui_t.szindex2, NumberType_Int32);
		}
	}

	property char remaptype
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'remaptype' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudioflexcontrollerui_t.remaptype, NumberType_Int8);
		}
	}
}

methodmap Texture < StudioHdrAddressObject
{
	public Texture(Address base, int index)
	{
		if (base == Address_Null || index < 0)
			return StudioHdrAddressObject.Invalid();

		Address address = base + view_as<Address>(g_Offsets.mstudiotexture_t.size) * index;
		return view_as<Texture>(StudioHdr_RegisterAddress(address));
	}

	property int sznameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'sznameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiotexture_t.sznameindex, NumberType_Int32);
		}
	}

	public void GetName(char[] buffer, int buffer_size)
	{
		this.Validate();
		
		StudioHdr.LoadStringFromAddress(this.address + view_as<Address>(this.sznameindex), buffer, buffer_size);
	}

	property int flags
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flags' [offset]
			return LoadFromAddress(this.address + g_Offsets.mstudiotexture_t.flags, NumberType_Int32);
		}
	}
}

// Functions to get CStudioHdr from model path & delete it.
static Handle load_model;
static Handle delete_model;

methodmap StudioHdr < StudioHdrAddressObject
{
	public static StudioHdr FromEntity(int entity)
	{
		char model[PLATFORM_MAX_PATH];
		GetEntPropString(entity, Prop_Data, "m_ModelName", model, sizeof(model));
		return StudioHdr(model);
	}
	
	// Constructor [model path]
	public StudioHdr(const char[] model_path)
	{
		if (!model_path[0])
		{
			return StudioHdrAddressObject.Invalid();
		}

		StudioHdr.Init();
		
		// SDKType_Address returns through an extra Address output parameter.
		Address CStudioHdr;
		SDKCall(load_model, CStudioHdr, model_path);
		if (CStudioHdr == Address_Null)
			return StudioHdrAddressObject.Invalid();

		// Read the first pointer using the engine's pointer width (32 or 64 bits).
		Address hdr = LoadAddressFromAddress(CStudioHdr);
		SDKCall(delete_model, CStudioHdr);
		return view_as<StudioHdr>(StudioHdr_RegisterAddress(hdr));
	}

	// buffer_size includes the terminating zero. Zero-size buffers are untouched.
	public static void LoadStringFromAddress(Address charptr, char[] buffer, int buffer_size)
	{
		if (buffer_size <= 0)
			return;
		buffer[0] = '\0';
		if (charptr == Address_Null)
			return;
		int current_char_index;
		while (current_char_index < buffer_size - 1)
		{
			char value = view_as<char>(LoadFromAddress(charptr + current_char_index, NumberType_Int8));
			if (!value)
				break;
			buffer[current_char_index++] = value;
		}
		buffer[current_char_index] = '\0';
	}

	// Loads raw cell bits; float arrays retain their IEEE-754 representation.
	public static void LoadArrayFromAddress(Address address, any[] buffer, int size, NumberType datasize = NumberType_Int32)
	{
		int datasize_bytes;
		switch (datasize)
		{
			case NumberType_Int8: datasize_bytes = 1;
			case NumberType_Int16: datasize_bytes = 2;
			case NumberType_Int32: datasize_bytes = 4;
			default:
			{
				ThrowError("Invalid StudioHdr array element size: %d", datasize);
				return;
			}
		}
		for (int current_index; current_index < size; current_index++)
		{
			buffer[current_index] = LoadFromAddress(address + view_as<Address>(datasize_bytes) * current_index, datasize);
		}
	}

	public static void Init()
	{
		if (load_model && delete_model)
			return;
		
#if !defined STUDIO_HDR_GAMEDATA
    #define STUDIO_HDR_GAMEDATA "studio_hdr.games"
#endif
		GameData gamedata = new GameData(STUDIO_HDR_GAMEDATA);
		
		if (!gamedata)
		{
			SetFailState("Couldn't find gamedata file '%s.txt'.", STUDIO_HDR_GAMEDATA);
		}

		// CStudioHdr *ModelSoundsCache_LoadModel( const char *filename )
		StartPrepSDKCall(SDKCall_Static);
		if (!PrepSDKCall_SetFromConf(gamedata, SDKConf_Signature, "ModelSoundsCache_LoadModel"))
		{
			delete gamedata;
			SetFailState("Missing signature 'ModelSoundsCache_LoadModel'");
		}
		PrepSDKCall_AddParameter(SDKType_String, SDKPass_Pointer);
		PrepSDKCall_SetReturnInfo(SDKType_Address, SDKPass_Plain);
		
		if (!(load_model = EndPrepSDKCall()))
		{
			SetFailState("Missing signature 'ModelSoundsCache_LoadModel'");
		}
		
		// void ModelSoundsCache_FinishModel( CStudioHdr *hdr )
		StartPrepSDKCall(SDKCall_Static);
		if (!PrepSDKCall_SetFromConf(gamedata, SDKConf_Signature, "ModelSoundsCache_FinishModel"))
		{
			delete gamedata;
			SetFailState("Missing signature 'ModelSoundsCache_FinishModel'");
		}
		PrepSDKCall_AddParameter(SDKType_Address, SDKPass_Plain);
		
		if (!(delete_model = EndPrepSDKCall()))
		{
			SetFailState("Missing signature 'ModelSoundsCache_FinishModel'");
		}

		// Load structs offsets:
		g_Offsets.LoadOffsets(gamedata);

		delete gamedata;
	}

	// Offsets

	property int id
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'id' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.id, NumberType_Int32);
		}
	}

	property int version
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'version' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.version, NumberType_Int32);
		}
	}

	property int checksum
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'checksum' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.checksum, NumberType_Int32);
		}
	}

	property int length
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'length' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.length, NumberType_Int32);
		}
	}

	public void get_eyeposition(float eyeposition[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.studiohdr_t.eyeposition, eyeposition, sizeof(eyeposition));
	}

	public void get_illumposition(float illumposition[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.studiohdr_t.illumposition, illumposition, sizeof(illumposition));
	}

	public void get_hull_min(float hull_min[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.studiohdr_t.hull_min, hull_min, sizeof(hull_min));
	}

	public void get_hull_max(float hull_max[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.studiohdr_t.hull_max, hull_max, sizeof(hull_max));
	}

	public void get_view_bbmin(float view_bbmin[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.studiohdr_t.view_bbmin, view_bbmin, sizeof(view_bbmin));
	}

	public void get_view_bbmax(float view_bbmax[3])
	{
		this.Validate();
		
		StudioHdr.LoadArrayFromAddress(this.address + g_Offsets.studiohdr_t.view_bbmax, view_bbmax, sizeof(view_bbmax));
	}

	property int flags
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flags' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.flags, NumberType_Int32);
		}
	}

	property int numbones
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numbones' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numbones, NumberType_Int32);
		}
	}

	property int boneindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'boneindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.boneindex, NumberType_Int32);
		}
	}

	property int numbonecontrollers
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numbonecontrollers' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numbonecontrollers, NumberType_Int32);
		}
	}

	property int bonecontrollerindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'bonecontrollerindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.bonecontrollerindex, NumberType_Int32);
		}
	}

	property int numhitboxsets
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numhitboxsets' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numhitboxsets, NumberType_Int32);
		}
	}

	property int hitboxsetindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'hitboxsetindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.hitboxsetindex, NumberType_Int32);
		}
	}

	property int numlocalanim
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numlocalanim' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numlocalanim, NumberType_Int32);
		}
	}

	property int localanimindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localanimindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.localanimindex, NumberType_Int32);
		}
	}

	property int numlocalseq
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numlocalseq' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numlocalseq, NumberType_Int32);
		}
	}

	property int localseqindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localseqindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.localseqindex, NumberType_Int32);
		}
	}

	property int activitylistversion
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'activitylistversion' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.activitylistversion, NumberType_Int32);
		}
	}

	property int eventsindexed
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'eventsindexed' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.eventsindexed, NumberType_Int32);
		}
	}

	property int numtextures
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numtextures' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numtextures, NumberType_Int32);
		}
	}

	property int textureindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'textureindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.textureindex, NumberType_Int32);
		}
	}

	property int numcdtextures
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numcdtextures' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numcdtextures, NumberType_Int32);
		}
	}

	property int cdtextureindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'cdtextureindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.cdtextureindex, NumberType_Int32);
		}
	}

	property int numskinref
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numskinref' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numskinref, NumberType_Int32);
		}
	}

	property int numskinfamilies
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numskinfamilies' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numskinfamilies, NumberType_Int32);
		}
	}

	property int skinindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'skinindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.skinindex, NumberType_Int32);
		}
	}

	property int numbodyparts
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numbodyparts' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numbodyparts, NumberType_Int32);
		}
	}

	property int bodypartindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'bodypartindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.bodypartindex, NumberType_Int32);
		}
	}

	property int numlocalattachments
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numlocalattachments' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numlocalattachments, NumberType_Int32);
		}
	}

	property int localattachmentindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localattachmentindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.localattachmentindex, NumberType_Int32);
		}
	}

	property int numlocalnodes
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numlocalnodes' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numlocalnodes, NumberType_Int32);
		}
	}

	property int localnodeindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localnodeindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.localnodeindex, NumberType_Int32);
		}
	}

	property int localnodenameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localnodenameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.localnodenameindex, NumberType_Int32);
		}
	}

	property int numflexdesc
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numflexdesc' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numflexdesc, NumberType_Int32);
		}
	}

	property int flexdescindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flexdescindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.flexdescindex, NumberType_Int32);
		}
	}

	property int numflexcontrollers
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numflexcontrollers' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numflexcontrollers, NumberType_Int32);
		}
	}

	property int flexcontrollerindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flexcontrollerindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.flexcontrollerindex, NumberType_Int32);
		}
	}

	property int numflexrules
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numflexrules' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numflexrules, NumberType_Int32);
		}
	}

	property int flexruleindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flexruleindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.flexruleindex, NumberType_Int32);
		}
	}

	property int numikchains
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numikchains' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numikchains, NumberType_Int32);
		}
	}

	property int ikchainindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'ikchainindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.ikchainindex, NumberType_Int32);
		}
	}

	property int nummouths
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'nummouths' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.nummouths, NumberType_Int32);
		}
	}

	property int mouthindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'mouthindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.mouthindex, NumberType_Int32);
		}
	}

	property int numlocalposeparameters
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numlocalposeparameters' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numlocalposeparameters, NumberType_Int32);
		}
	}

	property int localposeparamindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localposeparamindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.localposeparamindex, NumberType_Int32);
		}
	}

	property int surfacepropindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'surfacepropindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.surfacepropindex, NumberType_Int32);
		}
	}

	property int keyvalueindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'keyvalueindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.keyvalueindex, NumberType_Int32);
		}
	}

	property int keyvaluesize
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'keyvaluesize' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.keyvaluesize, NumberType_Int32);
		}
	}

	property int numlocalikautoplaylocks
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numlocalikautoplaylocks' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numlocalikautoplaylocks, NumberType_Int32);
		}
	}

	property int localikautoplaylockindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'localikautoplaylockindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.localikautoplaylockindex, NumberType_Int32);
		}
	}

	property float mass
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'mass' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.studiohdr_t.mass, NumberType_Int32));
		}
	}

	property int contents
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'contents' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.contents, NumberType_Int32);
		}
	}

	property int numincludemodels
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numincludemodels' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numincludemodels, NumberType_Int32);
		}
	}

	property int includemodelindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'includemodelindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.includemodelindex, NumberType_Int32);
		}
	}

	property int szanimblocknameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'szanimblocknameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.szanimblocknameindex, NumberType_Int32);
		}
	}

	property int numanimblocks
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numanimblocks' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numanimblocks, NumberType_Int32);
		}
	}

	property int animblockindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'animblockindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.animblockindex, NumberType_Int32);
		}
	}

	property int bonetablebynameindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'bonetablebynameindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.bonetablebynameindex, NumberType_Int32);
		}
	}

	property int constdirectionallightdot
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'constdirectionallightdot' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.constdirectionallightdot, NumberType_Int8);
		}
	}

	property int rootLOD
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'rootLOD' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.rootLOD, NumberType_Int8);
		}
	}

	property int numAllowedRootLODs
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numAllowedRootLODs' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numAllowedRootLODs, NumberType_Int8);
		}
	}

	property int numflexcontrollerui
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'numflexcontrollerui' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.numflexcontrollerui, NumberType_Int32);
		}
	}

	property int flexcontrolleruiindex
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flexcontrolleruiindex' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.flexcontrolleruiindex, NumberType_Int32);
		}
	}

	property float flVertAnimFixedPointScale
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'flVertAnimFixedPointScale' [offset]
			return view_as<float>(LoadFromAddress(this.address + g_Offsets.studiohdr_t.flVertAnimFixedPointScale, NumberType_Int32));
		}
	}

	property int surfacepropLookup
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'surfacepropLookup' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.surfacepropLookup, NumberType_Int32);
		}
	}

	property int studiohdr2index
	{
		public get()
		{
			this.Validate();
			
			// 'this' [base] + 'studiohdr2index' [offset]
			return LoadFromAddress(this.address + g_Offsets.studiohdr_t.studiohdr2index, NumberType_Int32);
		}
	}

	// Objects [Getters]

	public Bone GetBone(int index)
	{
		this.Validate();

		if (0 <= index < this.numbones)
		{
			return Bone(this.address + view_as<Address>(this.boneindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public BoneController GetBoneController(int index)
	{
		this.Validate();

		if (0 <= index < this.numbonecontrollers)
		{
			return BoneController(this.address + view_as<Address>(this.bonecontrollerindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public HitBoxSet GetHitBoxSet(int index)
	{
		this.Validate();

		if (0 <= index < this.numhitboxsets)
		{
			return HitBoxSet(this.address + view_as<Address>(this.hitboxsetindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public HitBox GetHitBox(int hitbox_set_index, int hitbox_index)
	{
		this.Validate();

		HitBoxSet hitbox_set = this.GetHitBoxSet(hitbox_set_index);
		if (hitbox_set.valid && (0 <= hitbox_index < hitbox_set.numhitboxes))
		{
			return hitbox_set.GetHitBox(hitbox_index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public Animation GetAnimation(int index)
	{
		this.Validate();

		if (0 <= index < this.numlocalanim)
		{
			return Animation(this.address + view_as<Address>(this.localanimindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}
	
	public Sequence GetSequence(int index)
	{
		this.Validate();

		if (0 <= index < this.numlocalseq)
		{
			return Sequence(this.address + view_as<Address>(this.localseqindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public BodyPart GetBodyPart(int index)
	{
		this.Validate();

		if (0 <= index < this.numbodyparts)
		{
			return BodyPart(this.address + view_as<Address>(this.bodypartindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public Attachment GetAttachment(int index)
	{
		this.Validate();

		if (0 <= index < this.numlocalattachments)
		{
			return Attachment(this.address + view_as<Address>(this.localattachmentindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public Flex GetFlex(int index)
	{
		this.Validate();

		if (0 <= index < this.numflexdesc)
		{
			return Flex(this.address + view_as<Address>(this.flexdescindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public FlexController GetFlexController(int index)
	{
		this.Validate();

		if (0 <= index < this.numflexcontrollers)
		{
			return FlexController(this.address + view_as<Address>(this.flexcontrollerindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public FlexRule GetFlexRule(int index)
	{
		this.Validate();

		if (0 <= index < this.numflexrules)
		{
			return FlexRule(this.address + view_as<Address>(this.flexruleindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public IKChain GetIKChain(int index)
	{
		this.Validate();

		if (0 <= index < this.numikchains)
		{
			return IKChain(this.address + view_as<Address>(this.ikchainindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public Mouth GetMouth(int index)
	{
		this.Validate();

		if (0 <= index < this.nummouths)
		{
			return Mouth(this.address + view_as<Address>(this.mouthindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public PoseParameter GetPoseParameter(int index)
	{
		this.Validate();

		if (0 <= index < this.numlocalposeparameters)
		{
			return PoseParameter(this.address + view_as<Address>(this.localposeparamindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public IncludeModel GetIncludeModel(int index)
	{
		this.Validate();

		if (0 <= index < this.numincludemodels)
		{
			return IncludeModel(this.address + view_as<Address>(this.includemodelindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public AnimationBlock GetAnimationBlock(int index)
	{
		this.Validate();

		if (0 <= index < this.numanimblocks)
		{
			return AnimationBlock(this.address + view_as<Address>(this.animblockindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public FlexControllerUI GetFlexControllerUI(int index)
	{
		this.Validate();

		if (0 <= index < this.numflexcontrollerui)
		{
			return FlexControllerUI(this.address + view_as<Address>(this.flexcontrolleruiindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}

	public Texture GetTexture(int index)
	{
		this.Validate();

		if (0 <= index < this.numtextures)
		{
			return Texture(this.address + view_as<Address>(this.textureindex), index);
		}

		return StudioHdrAddressObject.Invalid();
	}
	
	public void GetCdTexture(int index, char[] buffer, int buffer_size)
	{
		this.Validate();

		if (0 <= index < this.numcdtextures)
		{
			int charptr = LoadFromAddress(this.address + this.cdtextureindex + view_as<Address>(index) * 4, NumberType_Int32);
			StudioHdr.LoadStringFromAddress(this.address + charptr, buffer, buffer_size);
		}
		else ThrowError("Invalid index: %d (count: %d)", index, this.numcdtextures);
	}

}
