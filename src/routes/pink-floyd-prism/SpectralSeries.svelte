<script>
	import '#lib/styles/widget.scss';

	let era = $state('19c'); // '19c' | '20c'
	let activeSeries = $state('all'); // 'all' | 's' | 'p' | 'd' | 'f'

	const seriesMeta = [
		{
			id: 's',
			letter: 's',
			name19: 'Sharp (резкая)',
			name20: 'l = 0 · Шар',
			shapeLabel: 'Сфера (0 узлов)',
			color: '#38bdf8',
			desc19: 'Тонкие, чёткие, как бритва, линии (переходы ns → 3p).',
			desc20: 'l = 0: сферически симметричное облако («шар»), без узловых плоскостей.'
		},
		{
			id: 'p',
			letter: 'p',
			name19: 'Principal (главная)',
			name20: 'l = 1 · Гантель',
			shapeLabel: 'Восьмёрка (1 узел)',
			color: '#facc15',
			desc19: 'Самые мощные, жирные линии; видны и в излучении, и в поглощении (np → 3s).',
			desc20: 'l = 1: две лопасти, разделённые одной узловой плоскостью («гантель» или «восьмёрка»).'
		},
		{
			id: 'd',
			letter: 'd',
			name19: 'Diffuse (размытая)',
			name20: 'l = 2 · Клевер',
			shapeLabel: '4 лепестка (2 узла)',
			color: '#f472b6',
			desc19: 'Широкие, рыхлые полосы с расплывчатыми краями (nd → 3p).',
			desc20: 'l = 2: две узловые плоскости разрезают облако на «четырёхлистный клевер».'
		},
		{
			id: 'f',
			letter: 'f',
			name19: 'Fundamental (основная)',
			name20: 'l = 3 · Цветок',
			shapeLabel: '8 лепестков (3 узла)',
			color: '#a78bfa',
			desc19: 'Инфракрасная серия Бергмана (1907), почти точно ложащаяся в формулу Ридберга (nf → 3d).',
			desc20: 'l = 3: три узловые плоскости делят облако на сложный «восьмилепестковый цветок».'
		}
	];

	// Характерные линии натрия (условная шкала волновых чисел / длин волн от УФ до ИК)
	const lines = [
		{ id: 'p3', series: 'p', x: 92, wl: '285 нм (УФ)', width: 3.4, blur: 0, opacity: 0.78, jump: '5p → 3s', color: '#818cf8' },
		{ id: 'p2', series: 'p', x: 148, wl: '330 нм (УФ)', width: 4.5, blur: 0, opacity: 0.88, jump: '4p → 3s', color: '#a855f7' },
		{ id: 'd3', series: 'd', x: 215, wl: '498 нм', width: 6.5, blur: 2.2, opacity: 0.62, jump: '5d → 3p', color: '#22d3ee' },
		{ id: 's3', series: 's', x: 246, wl: '515 нм', width: 1.4, blur: 0, opacity: 0.82, jump: '6s → 3p', color: '#34d399' },
		{ id: 'd2', series: 'd', x: 288, wl: '568 нм', width: 8.0, blur: 2.8, opacity: 0.72, jump: '4d → 3p', color: '#a3e635' },
		{ id: 'p1', series: 'p', x: 325, wl: '589 нм (D-дублет)', width: 7.2, blur: 0.4, opacity: 1.0, jump: '3p → 3s', color: '#facc15' },
		{ id: 's2', series: 's', x: 358, wl: '616 нм', width: 1.6, blur: 0, opacity: 0.9, jump: '5s → 3p', color: '#fb923c' },
		{ id: 'd1', series: 'd', x: 418, wl: '819 нм (ИК)', width: 9.2, blur: 3.2, opacity: 0.78, jump: '3d → 3p', color: '#f87171' },
		{ id: 's1', series: 's', x: 468, wl: '1140 нм (ИК)', width: 1.7, blur: 0, opacity: 0.85, jump: '4s → 3p', color: '#ef4444' },
		{ id: 'f2', series: 'f', x: 504, wl: '1268 нм (ИК)', width: 2.8, blur: 0.6, opacity: 0.75, jump: '5f → 3d', color: '#c084fc' },
		{ id: 'f1', series: 'f', x: 536, wl: '1846 нм (ИК)', width: 3.2, blur: 0.8, opacity: 0.85, jump: '4f → 3d', color: '#a78bfa' }
	];

	const visibleLines = $derived(
		lines.map((line) => ({
			...line,
			dimmed: activeSeries !== 'all' && line.series !== activeSeries
		}))
	);

	const selectedMeta = $derived(
		seriesMeta.find((s) => s.id === activeSeries) ?? null
	);
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={era === '19c'}
				onclick={() => (era = '19c')}
			>
				XIX век: фотопластинка
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={era === '20c'}
				onclick={() => (era = '20c')}
			>
				XX век: формы орбиталей
			</button>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Серия:</span>
			<button
				type="button"
				class="z-widget-btn"
				class:active={activeSeries === 'all'}
				onclick={() => (activeSeries = 'all')}
			>
				Все
			</button>
			{#each seriesMeta as s}
				<button
					type="button"
					class="z-widget-btn"
					class:active={activeSeries === s.id}
					onclick={() => (activeSeries = s.id)}
				>
					{s.letter}
				</button>
			{/each}
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 248"
			aria-label="Спектральные серии натрия: фотопластинка XIX века и формы квантовых орбиталей XX века"
		>
			<defs>
				<filter id="diffuse-blur" x="-40%" y="-10%" width="180%" height="120%">
					<feGaussianBlur stdDeviation="2.1" />
				</filter>
			</defs>

			<!-- Шкала диапазонов сверху -->
			<text x="125" y="22" text-anchor="middle" fill="var(--w-text-muted)" font-size="8.8">
				← Ультрафиолет
			</text>
			<text x="290" y="22" text-anchor="middle" fill="var(--w-text-main)" font-size="9" font-weight="600">
				Видимый свет (спектр натрия)
			</text>
			<text x="480" y="22" text-anchor="middle" fill="var(--w-text-muted)" font-size="8.8">
				Инфракрасный (Бергман, 1907) →
			</text>

			<!-- Границы видимого диапазона -->
			<line x1="182" y1="30" x2="182" y2="146" stroke="var(--w-border-control)" stroke-dasharray="3 3" />
			<line x1="392" y1="30" x2="392" y2="146" stroke="var(--w-border-control)" stroke-dasharray="3 3" />

			<!-- Подложка спектрограммы: фотоэмульсия (XIX в.) или тёмный экран (XX в.) -->
			<rect
				x="54"
				y="34"
				width="506"
				height="92"
				rx="5"
				fill={era === '19c' ? '#e7e2d6' : '#0d0c0a'}
				stroke="var(--w-border-control)"
				stroke-width="1.6"
			/>

			<!-- Спектральные линии -->
			{#each visibleLines as line}
				<g opacity={line.dimmed ? '0.14' : line.opacity}>
					<rect
						x={line.x - line.width / 2}
						y="38"
						width={line.width}
						height="84"
						fill={era === '19c' ? '#1c1917' : line.color}
						filter={line.blur > 0 ? 'url(#diffuse-blur)' : undefined}
					/>

					<text
						x={line.x}
						y="142"
						text-anchor="middle"
						fill={era === '19c' ? 'var(--w-text-main)' : line.color}
						font-size="10.5"
						font-weight="700"
					>
						{line.series}
					</text>

					{#if era === '20c' && !line.dimmed}
						<text
							x={line.x}
							y="155"
							text-anchor="middle"
							fill="var(--w-text-muted)"
							font-size="7.5"
						>
							{line.jump}
						</text>
					{/if}
				</g>
			{/each}

			<!-- Карточки серий + геометрические формы орбиталей внизу -->
			{#each seriesMeta as s, i}
				<g
					opacity={activeSeries === 'all' || activeSeries === s.id ? '1' : '0.35'}
					style="cursor: pointer;"
					onclick={() => (activeSeries = activeSeries === s.id ? 'all' : s.id)}
				>
					<rect
						x={54 + i * 128}
						y="168"
						width="122"
						height="68"
						rx="5"
						fill="var(--w-bg-card)"
						stroke={activeSeries === s.id ? s.color : 'var(--w-border-control)'}
						stroke-width={activeSeries === s.id ? '1.6' : '1'}
					/>

					<!-- Заголовок карточки -->
					<text
						x={63 + i * 128}
						y="184"
						fill={era === '19c' ? 'var(--w-accent)' : s.color}
						font-size="11"
						font-weight="700"
					>
						{s.letter}
					</text>
					<text
						x={74 + i * 128}
						y="184"
						fill="var(--w-text-main)"
						font-size="8.4"
						font-weight="600"
					>
						{era === '19c' ? s.name19.split(' ')[0] : s.name20}
					</text>

					{#if era === '19c'}
						<text
							x={63 + i * 128}
							y="200"
							fill="var(--w-text-muted)"
							font-size="8.2"
						>
							{s.name19.split(' ')[1]}
						</text>
						<text
							x={63 + i * 128}
							y="224"
							fill="var(--w-text-muted)"
							font-size="7.5"
						>
							вид на фотопластинке
						</text>
					{:else}
						<!-- Мини-иконка формы орбитали справа в карточке -->
						<g transform="translate({152 + i * 128}, 212)">
							{#if s.id === 's'}
								<!-- Шар (сфера) -->
								<circle cx="0" cy="0" r="13" fill={s.color} fill-opacity="0.25" stroke={s.color} stroke-width="1.3" />
								<ellipse cx="0" cy="0" rx="13" ry="4.5" fill="none" stroke={s.color} stroke-width="0.8" stroke-dasharray="2 2" />
							{:else if s.id === 'p'}
								<!-- Гантель / восьмёрка -->
								<ellipse cx="-7" cy="0" rx="7" ry="5" fill={s.color} fill-opacity="0.32" stroke={s.color} stroke-width="1.3" />
								<ellipse cx="7" cy="0" rx="7" ry="5" fill={s.color} fill-opacity="0.14" stroke={s.color} stroke-width="1.3" />
								<line x1="0" y1="-12" x2="0" y2="12" stroke="var(--w-text-muted)" stroke-width="0.8" stroke-dasharray="2 2" />
							{:else if s.id === 'd'}
								<!-- Четырёхлистный клевер -->
								<g transform="rotate(45)">
									<ellipse cx="-6.5" cy="0" rx="6.5" ry="3.8" fill={s.color} fill-opacity="0.3" stroke={s.color} stroke-width="1.2" />
									<ellipse cx="6.5" cy="0" rx="6.5" ry="3.8" fill={s.color} fill-opacity="0.3" stroke={s.color} stroke-width="1.2" />
									<ellipse cx="0" cy="-6.5" rx="3.8" ry="6.5" fill={s.color} fill-opacity="0.14" stroke={s.color} stroke-width="1.2" />
									<ellipse cx="0" cy="6.5" rx="3.8" ry="6.5" fill={s.color} fill-opacity="0.14" stroke={s.color} stroke-width="1.2" />
								</g>
							{:else if s.id === 'f'}
								<!-- Восьмилепестковый цветок -->
								<ellipse cx="-7" cy="0" rx="7" ry="2.7" fill={s.color} fill-opacity="0.3" stroke={s.color} stroke-width="1" />
								<ellipse cx="7" cy="0" rx="7" ry="2.7" fill={s.color} fill-opacity="0.3" stroke={s.color} stroke-width="1" />
								<ellipse cx="0" cy="-7" rx="2.7" ry="7" fill={s.color} fill-opacity="0.15" stroke={s.color} stroke-width="1" />
								<ellipse cx="0" cy="7" rx="2.7" ry="7" fill={s.color} fill-opacity="0.15" stroke={s.color} stroke-width="1" />
								<g transform="rotate(45)">
									<ellipse cx="-6.5" cy="0" rx="6.5" ry="2.5" fill={s.color} fill-opacity="0.15" stroke={s.color} stroke-width="1" />
									<ellipse cx="6.5" cy="0" rx="6.5" ry="2.5" fill={s.color} fill-opacity="0.15" stroke={s.color} stroke-width="1" />
									<ellipse cx="0" cy="-6.5" rx="2.5" ry="6.5" fill={s.color} fill-opacity="0.3" stroke={s.color} stroke-width="1" />
									<ellipse cx="0" cy="6.5" rx="2.5" ry="6.5" fill={s.color} fill-opacity="0.3" stroke={s.color} stroke-width="1" />
								</g>
							{/if}
						</g>

						<text
							x={63 + i * 128}
							y="206"
							fill="var(--w-text-body)"
							font-size="7.8"
						>
							{s.shapeLabel.split(' ')[0]}
						</text>
						<text
							x={63 + i * 128}
							y="220"
							fill="var(--w-text-muted)"
							font-size="7.5"
						>
							{s.shapeLabel.split(' ').slice(1).join(' ')}
						</text>
					{/if}
				</g>
			{/each}
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if selectedMeta}
				<b>Серия {selectedMeta.letter} — {era === '19c' ? selectedMeta.name19 : selectedMeta.name20}.</b>
				{era === '19c' ? selectedMeta.desc19 : selectedMeta.desc20}
			{:else if era === '19c'}
				<b>Фотопластинка конца XIX века.</b> На негативе светлые линии выглядят тёмными штрихами: <b>s</b> — узкие как игла, <b>p</b> — самые жирные и яркие, <b>d</b> — размытые по краям, <b>f</b> — уходят в инфракрасную область.
			{:else}
				<b>Геометрия орбиталей XX века.</b> Каждая серия соответствует форме электронного облака: <b>s</b> — шар, <b>p</b> — гантель-восьмёрка, <b>d</b> — четырёхлистный клевер, <b>f</b> — восьмилепестковый цветок.
			{/if}
		</div>
	</div>
</div>
