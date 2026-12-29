-- 터미널 환경에 따른 Kitty Graphics Protocol 및 플레이스홀더 조건부 활성화
-- Ghostty: Unicode Placeholder(U=1) 지원 -> SNACKS_GHOSTTY=true
-- WezTerm / SSH / 기타 터미널: Unicode Placeholder 미지원 -> Fallback 렌더링 사용 (SNACKS_WEZTERM=true)
local term_program = vim.env.TERM_PROGRAM or ""
local term = vim.env.TERM or ""

if term_program:lower():find("ghostty") or vim.env.GHOSTTY_RESOURCES_DIR or term:find("ghostty") then
	vim.env.SNACKS_GHOSTTY = "true"
	vim.env.SNACKS_WEZTERM = nil
else
	-- Ghostty가 아닌 모든 환경(WezTerm, Windows SSH 접속, xterm 등)에서는
	-- WezTerm 크래시(U=1 미지원)를 방지하기 위해 placeholders를 끄고 Fallback 렌더링을 사용
	vim.env.SNACKS_GHOSTTY = nil
	vim.env.SNACKS_WEZTERM = "true"
end

return {
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		opts = {
			image = {
				enabled = true,
				force = true,
				-- snacks 기본값에서 pdf만 제외. 넣어두면 snacks와 아래 뷰어가 같은 PDF를 두 번 렌더링함
				-- stylua: ignore
				formats = {
					"png", "jpg", "jpeg", "gif", "bmp", "webp", "tiff", "heic", "avif",
					"mp4", "mov", "avi", "mkv", "webm", "icns",
				},
				convert = {
					magick = {
						-- -trim 옵션을 제거하여 원본 PDF 페이지의 종횡비와 규격(A4, 16:9 등) 및 여백을 온전히 보존
						pdf = { "-density", 192, "{src}[{page}]", "-background", "white", "-alpha", "remove" },
					},
				},
			},
		},
		config = function(_, opts)
			if not require("snacks").did_setup then
				require("snacks").setup(opts)
			end

			local group = vim.api.nvim_create_augroup("snacks_pdf_viewer", { clear = true })
			-- PDF 버퍼는 비어 있으므로 :w가 원본 파일을 덮어쓰지 않도록 막음
			vim.api.nvim_create_autocmd("BufWriteCmd", {
				group = group,
				pattern = "*.pdf",
				callback = function(ev)
					vim.bo[ev.buf].modified = false
				end,
			})
			vim.api.nvim_create_autocmd({ "BufReadCmd", "BufEnter" }, {
				group = group,
				pattern = "*.pdf",
				callback = function(ev)
					local bufnr = ev.buf
					local file = vim.api.nvim_buf_get_name(bufnr)
					if file == "" or not file:match("%.pdf$") then
						return
					end

					-- PDF 버퍼 기본 설정 (수정 방지, 스왑파일 끄기)
					vim.bo[bufnr].swapfile = false
					vim.bo[bufnr].modifiable = false
					vim.bo[bufnr].filetype = "pdf"

					if vim.b[bufnr].pdf_initialized then
						return
					end
					vim.b[bufnr].pdf_initialized = true

					-- 총 페이지 수 계산 (pdfinfo 활용)
					local total_pages = 1
					local info = vim.fn.systemlist({ "pdfinfo", file })
					for _, line in ipairs(info) do
						local p = line:match("^Pages:%s+(%d+)")
						if p then
							total_pages = tonumber(p) or 1
							break
						end
					end

					local current_page = 1
					local zoom = 1.0
					local placement = nil -- 현재 화면에 있는 이미지
					local active = false -- 터미널 감지가 끝났고 포커스가 있는 상태
					local default_cell_ratio = 2.35
					local function get_cell_ratio()
						if vim.g.pdf_cell_ratio then
							return vim.g.pdf_cell_ratio
						end

						return default_cell_ratio
					end

					-- 현재 이미지를 터미널에서 제거
					local function clear()
						if placement then
							-- snacks의 로딩 스피너는 변환 중에 닫힌 이미지를 감지하지 못하고 계속 돌기 때문에
							-- 실패한 이미지로 보이게 해서 멈춤
							placement.img = setmetatable({
								failed = function()
									return true
								end,
							}, { __index = placement.img })
							placement = nil
						end
						Snacks.image.placement.clean(bufnr)
						-- placement.clean() deletes the terminal image, but Snacks keeps its cached
						-- image marked as sent. Clear that cache so revisiting a page resends it.
						Snacks.image.image.clear()
					end

					local function render(page, zoom_delta)
						if page then
							current_page = page
						end
						if current_page < 1 then
							current_page = 1
						elseif current_page > total_pages then
							current_page = total_pages
						end

						if zoom_delta then
							zoom = math.max(0.3, math.min(2.5, zoom + zoom_delta))
						end

						local p_opts = {
							conceal = true,
							auto_resize = true,
						}

						clear()
						local p = Snacks.image.placement.new(bufnr, file .. "#page=" .. current_page, p_opts)
						placement = p
						-- 로딩 표시가 버퍼를 수정됨으로 바꾸면 :q, :bd가 거부됨 (E37, E89)
						vim.bo[bufnr].modified = false
						if p then
							local orig_state = p.state
							p.state = function(self)
								local s = orig_state(self)
								if self.img and self.img.file and vim.fn.filereadable(self.img.file) == 1 then
									local cur_win = vim.fn.bufwinid(bufnr)
									local win_w = cur_win > 0 and vim.api.nvim_win_get_width(cur_win) or vim.o.columns
									-- 상단 1행 버퍼 시작 위치 및 하단 상태표시줄 충돌 방지를 위한 안전 여백 (1행)
									local win_h = math.max(1, (cur_win > 0 and vim.api.nvim_win_get_height(cur_win) or (vim.o.lines - 2)) - 1)

									local dim = Snacks.image.util.dim(self.img.file)

									-- 셀 종횡비 (높이 / 너비). 수동 설정이 있으면 터미널 감지값보다 우선합니다.
									local ratio = get_cell_ratio()

									-- 셀 좌표계에서의 종횡비 (c / r)
									local aspect = (dim.width / dim.height) * ratio

									local fit_mode = vim.b[bufnr].pdf_fit_mode or "page" -- "page" | "width" | "height"
									local base_w, base_h
									local h_for_w = math.floor(win_w / aspect + 0.5)

									if fit_mode == "width" then
										base_w = win_w
										base_h = h_for_w
									elseif fit_mode == "height" then
										base_w = math.floor(win_h * aspect + 0.5)
										base_h = win_h
									else -- "page" (Fit to window while preserving aspect ratio)
										if h_for_w <= win_h then
											base_w = win_w
											base_h = h_for_w
										else
											base_w = math.floor(win_h * aspect + 0.5)
											base_h = win_h
										end
									end

									local target_w = math.floor(base_w * zoom + 0.5)
									local target_h = math.floor(base_h * zoom + 0.5)

									s.loc.width = math.min(290, math.max(1, target_w))
									s.loc.height = math.min(290, math.max(1, target_h))
								end
								return s
							end
							p:update()
						end

						vim.api.nvim_echo({
							{ string.format(" PDF: [%d / %d]", current_page, total_pages), "Title" },
						}, false, {})
					end

					-- 버퍼가 현재 탭에 보이면 이미지를 띄우고, 보이지 않으면 제거.
					-- 버퍼를 닫거나 숨겨도 snacks는 터미널에 삭제 명령을 보내지 않으므로 직접 처리함
					local function sync()
						local visible = active and vim.api.nvim_buf_is_loaded(bufnr) and vim.fn.bufwinid(bufnr) > 0
						local shown = placement ~= nil and not placement.closed
						if visible and not shown then
							render()
						elseif shown and not visible then
							clear()
						end
					end

					local buf_group = vim.api.nvim_create_augroup("snacks_pdf_viewer_" .. bufnr, { clear = true })
					-- ExitPre: 종료가 취소되면 snacks가 지운 이미지를 다시 표시
					vim.api.nvim_create_autocmd(
						{ "BufWinEnter", "BufWinLeave", "BufUnload", "WinClosed", "TabEnter", "ExitPre" },
						{
							group = buf_group,
							callback = function()
								vim.schedule(sync)
								return not vim.api.nvim_buf_is_valid(bufnr) -- true면 autocmd 삭제
							end,
						}
					)
					vim.api.nvim_create_autocmd("VimLeavePre", { group = buf_group, callback = clear })

					-- tmux focus-events lets Nvim clean terminal graphics when this pane is hidden.
					vim.api.nvim_create_autocmd("FocusLost", {
						group = buf_group,
						buffer = bufnr,
						callback = function()
							active = false
							sync()
						end,
					})
					vim.api.nvim_create_autocmd("FocusGained", {
						group = buf_group,
						callback = function()
							active = true
							sync()
						end,
					})

					-- 첫 페이지 렌더링
					Snacks.image.terminal.detect(function()
						active = true
						vim.schedule(sync)
					end)

					local map_opts = { buffer = bufnr, silent = true }

					-- 페이지 이동 키맵
					vim.keymap.set("n", "n", function()
						render(current_page + 1)
					end, vim.tbl_extend("force", map_opts, { desc = "Next PDF page" }))

					vim.keymap.set("n", "p", function()
						render(current_page - 1)
					end, vim.tbl_extend("force", map_opts, { desc = "Prev PDF page" }))

					vim.keymap.set("n", "J", function()
						render(current_page + 1)
					end, vim.tbl_extend("force", map_opts, { desc = "Next PDF page" }))

					vim.keymap.set("n", "K", function()
						render(current_page - 1)
					end, vim.tbl_extend("force", map_opts, { desc = "Prev PDF page" }))

					-- 확대 / 축소 / 리셋 키맵
					vim.keymap.set("n", "+", function()
						render(nil, 0.15)
					end, vim.tbl_extend("force", map_opts, { desc = "Zoom in (+15%)" }))

					vim.keymap.set("n", "=", function()
						render(nil, 0.15)
					end, vim.tbl_extend("force", map_opts, { desc = "Zoom in (+15%)" }))

					vim.keymap.set("n", "z", function()
						render(nil, 0.15)
					end, vim.tbl_extend("force", map_opts, { desc = "Zoom in (+15%)" }))

					vim.keymap.set("n", "-", function()
						render(nil, -0.15)
					end, vim.tbl_extend("force", map_opts, { desc = "Zoom out (-15%)" }))

					vim.keymap.set("n", "_", function()
						render(nil, -0.15)
					end, vim.tbl_extend("force", map_opts, { desc = "Zoom out (-15%)" }))

					vim.keymap.set("n", "x", function()
						render(nil, -0.15)
					end, vim.tbl_extend("force", map_opts, { desc = "Zoom out (-15%)" }))

					-- 맞춤 모드 키맵
					vim.keymap.set("n", "0", function()
						vim.b[bufnr].pdf_fit_mode = "page"
						zoom = 1.0
						render(nil, nil)
					end, vim.tbl_extend("force", map_opts, { desc = "Reset zoom (Fit to page, 100%)" }))

					vim.keymap.set("n", "w", function()
						vim.b[bufnr].pdf_fit_mode = "width"
						zoom = 1.0
						render(nil, nil)
					end, vim.tbl_extend("force", map_opts, { desc = "Fit to window width" }))

					vim.keymap.set("n", "h", function()
						vim.b[bufnr].pdf_fit_mode = "height"
						zoom = 1.0
						render(nil, nil)
					end, vim.tbl_extend("force", map_opts, { desc = "Fit to window height" }))

					vim.keymap.set("n", "r", function()
						render(nil, nil)
					end, vim.tbl_extend("force", map_opts, { desc = "Redraw PDF page" }))

					-- 종횡비 미세 조정 키맵 (Windows 터미널 폰트 비율 실시간 조정)
					vim.keymap.set("n", "[", function()
						local r = get_cell_ratio()
						vim.g.pdf_cell_ratio = math.max(1.0, math.min(3.0, r - 0.05))
						render(nil, nil)
					end, vim.tbl_extend("force", map_opts, { desc = "Decrease cell ratio (-0.05, taller)" }))

					vim.keymap.set("n", "]", function()
						local r = get_cell_ratio()
						vim.g.pdf_cell_ratio = math.max(1.0, math.min(3.0, r + 0.05))
						render(nil, nil)
					end, vim.tbl_extend("force", map_opts, { desc = "Increase cell ratio (+0.05, wider)" }))

					vim.keymap.set("n", "\\", function()
						vim.g.pdf_cell_ratio = nil
						render(nil, nil)
					end, vim.tbl_extend("force", map_opts, { desc = "Reset cell ratio to default" }))

					-- 특정 페이지 점프 명령어 (:PDFPage 5)
					vim.api.nvim_buf_create_user_command(bufnr, "PDFPage", function(c)
						local num = tonumber(c.args)
						if num then
							render(num)
						else
							vim.notify("숫자를 입력해주세요 (예: :PDFPage 5)", vim.log.levels.WARN)
						end
					end, { nargs = 1, desc = "Jump to PDF page" })

					-- 종횡비 수동 설정 명령어 (:PDFRatio 1.95)
					vim.api.nvim_buf_create_user_command(bufnr, "PDFRatio", function(c)
						local r = tonumber(c.args)
						if r and r >= 0.5 and r <= 4.0 then
							vim.g.pdf_cell_ratio = r
							render(nil, nil)
						else
							vim.notify("올바른 종횡비를 입력해주세요 (예: :PDFRatio 2.0 또는 :PDFRatio 1.95)", vim.log.levels.WARN)
						end
					end, { nargs = 1, desc = "Set font cell aspect ratio" })
				end,
			})
		end,
	},
}
