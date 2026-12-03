extends RefCounted
# Cap GPU copies, not the original private source artwork.
const COVER_LONG_EDGE=1536
const SPINE_LONG_EDGE=1024
const MAX_VIEWPORT_EDGE=960

static func texture(im: Image,limit: int=COVER_LONG_EDGE) -> Texture2D:
	if im==null or im.is_empty(): return null
	var longest: int=maxi(im.get_width(),im.get_height())
	if longest>limit:
		var factor: float=float(limit)/longest
		im.resize(maxi(1,roundi(im.get_width()*factor)),maxi(1,roundi(im.get_height()*factor)),Image.INTERPOLATE_LANCZOS)
	im.convert(Image.FORMAT_RGBA8)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

static func shrink_for(extent: Vector2) -> int:
	return maxi(1,ceili(maxf(extent.x,extent.y)/MAX_VIEWPORT_EDGE))

static func attach(host: SubViewportContainer,vp: SubViewport) -> Callable:
	var redraw:=func():
		if not is_instance_valid(host) or not is_instance_valid(vp): return
		if not host.is_visible_in_tree():
			vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
			return
		var shrink: int=shrink_for(host.size)
		if host.stretch_shrink!=shrink: host.stretch_shrink=shrink
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	host.resized.connect(redraw)
	host.visibility_changed.connect(redraw)
	redraw.call_deferred()
	return redraw
