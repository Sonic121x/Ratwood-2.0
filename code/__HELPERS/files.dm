//Sends resource files to client cache
/client/proc/getFiles(...)
	for(var/file in args)
		src << browse_rsc(file)

/proc/wrap_file(filepath)
	if(IsAdminAdvancedProcCall())
		// Admins shouldnt fuck with this
		to_chat(usr, "<span class='boldannounceooc'>检测到高级过程调用，已阻止加载文件。</span>")
		message_admins("[key_name(usr)] 试图通过高级过程调用加载文件。")
		log_admin("[key_name(usr)] 试图通过高级过程调用加载文件。")
		return

	return file(filepath)

/proc/wrap_file2text(filepath)
	if(IsAdminAdvancedProcCall())
		// Admins shouldnt fuck with this
		to_chat(usr, "<span class='boldannounceooc'>检测到高级过程调用，已阻止加载文件。</span>")
		message_admins("[key_name(usr)] 试图通过高级过程调用加载文件。")
		log_admin("[key_name(usr)] 试图通过高级过程调用加载文件。")
		return

	return file2text(filepath)


/client/proc/browse_files(root="data/logs/", max_iterations=10, list/valid_extensions=list("txt","log","htm", "html"))
	var/path = root

	for(var/i=0, i<max_iterations, i++)
		var/list/choices = flist(path)
		if(path != root)
			choices.Insert(1,"/")

		var/choice = input(src,"选择要访问的文件：","下载",null) as null|anything in sortList(choices)
		switch(choice)
			if(null)
				return
			if("/")
				path = root
				continue
		path += choice

		if(copytext(path,-1,0) != "/")		//didn't choose a directory, no need to iterate again
			break
	var/extensions
	for(var/i in valid_extensions)
		if(extensions)
			extensions += "|"
		extensions += "[i]"
	var/regex/valid_ext = new("\\.([extensions])$", "i")
	if( !fexists(path) || !(valid_ext.Find(path)) )
		to_chat(src, "<font color='red'>错误：browse_files()：找不到文件或文件无效（[path]）。</font>")
		return

	return path

#define FTPDELAY 200	//200 tick delay to discourage spam
#define ADMIN_FTPDELAY_MODIFIER 0.5		//Admins get to spam files faster since we ~trust~ them!
/*	This proc is a failsafe to prevent spamming of file requests.
	It is just a timer that only permits a download every [FTPDELAY] ticks.
	This can be changed by modifying FTPDELAY's value above.

	PLEASE USE RESPONSIBLY, Some log files can reach sizes of 4MB!	*/
/client/proc/file_spam_check()
	var/time_to_wait = GLOB.fileaccess_timer - world.time
	if(time_to_wait > 0)
		to_chat(src, "<font color='red'>错误：file_spam_check()：请求过于频繁，请等待[DisplayTimeText(time_to_wait, chinese=TRUE)]。</font>")
		return 1
	var/delay = FTPDELAY
	if(holder)
		delay *= ADMIN_FTPDELAY_MODIFIER
	GLOB.fileaccess_timer = world.time + delay
	return 0
#undef FTPDELAY
#undef ADMIN_FTPDELAY_MODIFIER

/**
 * Takes a directory and returns every file within every sub directory.
 * If extensions_filter is provided then only files that end in that extension are given back.
 * If extensions_filter is a list, any file that matches at least one entry is given back.
 */
/proc/pathwalk(path, extensions_filter)
	var/list/jobs = list(path)
	var/list/filenames = list()

	while(jobs.len)
		var/current_dir = pop(jobs)
		var/list/new_filenames = flist(current_dir)
		for(var/new_filename in new_filenames)
			// if filename ends in / it is a directory, append to currdir
			if(findtext(new_filename, "/", -1))
				jobs += "[current_dir][new_filename]"
				continue
			// filename extension filtering
			if(extensions_filter)
				if(islist(extensions_filter))
					for(var/allowed_extension in extensions_filter)
						if(endswith(new_filename, allowed_extension))
							filenames += "[current_dir][new_filename]"
							break
				else if(endswith(new_filename, extensions_filter))
					filenames += "[current_dir][new_filename]"
			else
				filenames += current_dir + new_filename
				filenames += "[current_dir][new_filename]"
	return filenames

/proc/pathflatten(path)
	return replacetext(path, "/", "_")

#define MUSIC_MAX_SIZE (500 * 1024) // 自定义修改：保留本地乐器和音乐盒共用的 500 KiB 上传上限
#define MUSIC_MAX_LENGTH (15 MINUTES)

/proc/music_upload(mob/user, atom/source, path, max_size = MUSIC_MAX_SIZE)
	var/ckey = user?.ckey
	if(!ckey)
		return

	var/client/uploader = user.client
	if(uploader)
		uploader.upload_limit = max_size
		uploader.upload_exts = list(".ogg")

	var/infile = input(user, "选择一首新曲子", "[source]") as null|file

	if(uploader)
		uploader.upload_limit = null
		uploader.upload_exts = null

	if(!infile || QDELETED(user) || QDELETED(source) || user.ckey != ckey)
		return

	var/filename = "[infile]"
	filename = copytext(filename, findlasttext(filename, "/") + 1)
	filename = copytext(filename, findlasttext(filename, "\\") + 1)
	filename = SANITIZE_FILENAME(filename)
	while(length(filename) && (copytext(filename, 1, 2) == "." || copytext(filename, 1, 2) == " "))
		filename = copytext(filename, 2)

	if(length(filename) < 5 || LOWER_TEXT(copytext(filename, -4)) != ".ogg")
		to_chat(user, span_warning("曲目必须是 OGG 格式。"))
		return
	if(length(filename) > 96)
		to_chat(user, span_warning("文件名太长了。"))
		return

	var/static/list/reserved = list(
		"con", "prn", "aux", "nul",
		"com1", "com2", "com3", "com4", "com5", "com6", "com7", "com8", "com9",
		"lpt1", "lpt2", "lpt3", "lpt4", "lpt5", "lpt6", "lpt7", "lpt8", "lpt9",
	)
	if(LOWER_TEXT(copytext(filename, 1, -4)) in reserved)
		to_chat(user, span_warning("不能使用这个文件名。"))
		return

	var/size = length(infile)
	if(size < 64)
		to_chat(user, span_warning("这个文件不是有效的音频。"))
		return
	if(size > max_size)
		to_chat(user, span_warning("文件太大，不能超过 [round(max_size / 1024)] KiB。"))
		return

	var/static/notch = 0
	notch = WRAP(notch + 1, 0, SHORT_REAL_LIMIT)
	var/scratch = "tmp/musicupload.[ckey].[notch].ogg"
	if(!fcopy(infile, scratch))
		to_chat(user, span_warning("无法上传曲目。"))
		return

	var/duration = SSsounds.get_sound_length(scratch)
	if(duration <= 0)
		fdel(scratch)
		message_admins("[ADMIN_LOOKUPFLW(user)] 尝试上传 [filename]（[size] 字节），但该文件无法作为音频播放。")
		log_game("[key_name(user)] 尝试上传无法解码的音频 [filename]（[size] 字节）。")
		to_chat(user, span_warning("这个文件不是有效的音频。"))
		return
	if(duration > MUSIC_MAX_LENGTH)
		fdel(scratch)
		to_chat(user, span_warning("曲目太长，不能超过 [MUSIC_MAX_LENGTH / (1 MINUTES)] 分钟。"))
		return

	var/header = file2text(scratch)
	if(length(header) && copytext(header, 1, 5) != "OggS")
		fdel(scratch)
		message_admins("[ADMIN_LOOKUPFLW(user)] 尝试上传 [filename]（[size] 字节），但该文件不是 OGG 格式。")
		log_game("[key_name(user)] 尝试上传非 OGG 格式的文件 [filename]（[size] 字节）。")
		to_chat(user, span_warning("曲目必须是 OGG 格式。"))
		return

	if(QDELETED(source))
		fdel(scratch)
		return

	path ||= "[SONG_UPLOAD_FOLDER][ckey]/[filename]"
	if(!fcopy(scratch, path))
		fdel(scratch)
		to_chat(user, span_warning("无法上传曲目。"))
		return
	fdel(scratch)

	message_admins("[ADMIN_LOOKUPFLW(user)] 上传了曲目 [filename]，大小为 [round(size / (1024 * 1024), 0.01)] MiB，时长 [round(duration / (1 SECONDS))] 秒。")
	log_game("[key_name(user)] 将音乐文件上传到了 [path]（[size] 字节）。")
	return file(path)

#undef MUSIC_MAX_SIZE
#undef MUSIC_MAX_LENGTH

/// Save file as an external file then md5 it.
/// Used because md5ing files stored in the rsc sometimes gives incorrect md5 results.
/// https://www.byond.com/forum/post/2611357
/proc/md5asfile(file)
	var/static/notch = 0
	// its importaint this code can handle md5filepath sleeping instead of hard blocking, if it's converted to use rust_g.
	var/filename = "tmp/md5asfile.[world.realtime].[world.timeofday].[world.time].[world.tick_usage].[notch]"
	notch = WRAP(notch+1, 0, 2**15)
	fcopy(file, filename)
	. = rustg_hash_file(RUSTG_HASH_MD5, filename)
	fdel(filename)
