"""Moves a MakeHuman body, made in its own stance and proportions, onto the game's joints.

Each MakeHuman bone gets one transform that carries its rest segment onto the game's segment: turned
the least it can from its parent's turn, stretched along its own length only (a longer shin is not
a thicker one), and moved to the game's joint. Vertices follow by their skin weights. The hand is
turned by its whole frame (wrist to middle knuckle, index to little finger) so the palm faces as the
game's does."""
import numpy as np
from mathutils import Matrix, Vector

# MakeHuman's game_engine rig names against the game's.
RENAMED = {"Root": "root", "head": "Head"}
TORSO = ("pelvis", "spine_01", "spine_02", "spine_03")
SPINE_BLEND = 0.05   # metres either side of a spine joint over which one bone hands over to the next


def game_name(mh_name):
    return RENAMED.get(mh_name, mh_name)


def _least_turn(a, b):
    """The smallest rotation taking direction a to direction b."""
    a = a.normalized()
    b = b.normalized()
    if (a - b).length < 1e-9:
        return Matrix.Identity(3)
    return a.rotation_difference(b).to_matrix()


def _frame(along, across):
    x = along.normalized()
    z = x.cross(across).normalized()
    y = z.cross(x)
    return Matrix((x, y, z)).transposed()


def _hand_frames(side, mh_heads, rig):
    names = [f"hand_{side}", f"middle_01_{side}", f"index_01_{side}", f"pinky_01_{side}"]
    wrist, middle, index, pinky = [mh_heads[n] for n in names]
    mh = _frame(middle - wrist, pinky - index)
    wrist, middle, index, pinky = [rig.at[n] for n in names]
    return mh, _frame(middle - wrist, pinky - index)


def bone_transforms(mh_bones, rig, head_scale):
    """For each MakeHuman bone (parents first): a 4x4 carrying its rest onto the game's joints.
    mh_bones: [(name, parent name or None, head, tail)] in world space."""
    mh_heads = {name: head for name, _, head, _ in mh_bones}
    turns = {}
    out = {}
    for name, parent, head, tail in mh_bones:
        game = game_name(name)
        child = next((n for n, p, _, _ in mh_bones if p == name and game_name(n) == _points_at(game)), None)
        mh_tail = mh_heads[child] if child else tail
        target_head = rig.at[game]
        target_tail = rig.tail(game)
        parent_turn = turns.get(parent, Matrix.Identity(3))
        rest_dir = mh_tail - head
        stretch = Matrix.Identity(3)
        if game in TORSO:
            # one even stretch from hips to neck: the game's spine joints sit elsewhere along it,
            # and the weights are re-spread to them afterwards (respread_torso)
            rest_dir = mh_heads["neck_01"] - mh_heads["pelvis"]
            want = rig.at["neck_01"] - rig.at["pelvis"]
            turn = _least_turn(rest_dir, want)
            stretch = Matrix.Scale(want.length / rest_dir.length, 3, rest_dir.normalized())
            turns[name] = turn
            out[name] = Matrix.Translation(rig.at["pelvis"]) @ (turn @ stretch).to_4x4() @ Matrix.Translation(-mh_heads["pelvis"])
            continue
        if game.startswith("hand_"):
            mh_frame, game_frame = _hand_frames(game[-1], mh_heads, rig)
            turn = game_frame @ mh_frame.transposed()
            stretch = Matrix.Scale((target_tail - target_head).length / rest_dir.length, 3)
        elif target_tail is None:
            turn = parent_turn
            if game == "Head":
                stretch = Matrix.Scale(head_scale, 3)
        else:
            want = target_tail - target_head
            turn = _least_turn(parent_turn @ rest_dir, want) @ parent_turn
            stretch = Matrix.Scale(want.length / rest_dir.length, 3, rest_dir.normalized())
        turns[name] = turn
        linear = turn @ stretch
        out[name] = Matrix.Translation(target_head) @ linear.to_4x4() @ Matrix.Translation(-head)
    return out


def _points_at(game):
    from .rig import POINTS_AT
    return POINTS_AT.get(game)


def skin(points, weights, transforms):
    """Linear blend: points (n,3), weights {bone: (n,)} already summing to 1, transforms {bone: 4x4}."""
    homogeneous = np.concatenate([points, np.ones((len(points), 1))], axis=1)
    out = np.zeros((len(points), 3))
    for bone, w in weights.items():
        m = np.array(transforms[bone])
        out += (homogeneous @ m.T)[:, :3] * w[:, None]
    return out


def respread_torso(heights, weights, rig):
    """Shares each vertex's torso weight (pelvis and spine together) among those bones again by its
    height against the game's spine joints, so the torso bends where the game's skeleton does.
    heights: (n,) z after the fit; weights: {game bone name: (n,)}, changed in place."""
    total = sum(weights[b] for b in TORSO)
    above = []
    for joint in TORSO[1:]:
        z = rig.at[joint].z
        t = np.clip((heights - (z - SPINE_BLEND)) / (2 * SPINE_BLEND), 0.0, 1.0)
        above.append(t * t * (3 - 2 * t))
    shares = [1 - above[0], above[0] - above[1], above[1] - above[2], above[2]]
    for bone, share in zip(TORSO, shares):
        weights[bone] = total * np.clip(share, 0.0, 1.0)
