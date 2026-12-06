<script>
	import '#lib/styles/widget.scss';

	let { imgSrc = '' } = $props();

	let frame = $state('earth'); // 'earth' | 'ship'
	let beta = $state(0.75);
	let gamma = $derived(1 / Math.sqrt(1 - beta * beta));
	let scaleFactor = $derived(1 / gamma);

	// Центрированная симметричная геометрия на всю ширину холста (640 px)
	const CENTER_X = 320;
	const BASE_HALF_DIST = 235; // полная дистанция от Земли до звезды = 470 px

	let halfDist = $derived(frame === 'earth' ? BASE_HALF_DIST : BASE_HALF_DIST * scaleFactor);
	let earthX = $derived(CENTER_X - halfDist);
	let starX = $derived(CENTER_X + halfDist);
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Наблюдатель:</span>
			<button
				class="z-widget-btn"
				class:active={frame === 'earth'}
				onclick={() => (frame = 'earth')}
			>
				С Земли
			</button>
			<button
				class="z-widget-btn"
				class:active={frame === 'ship'}
				onclick={() => (frame = 'ship')}
			>
				Из звездолёта
			</button>
		</div>

		<label class="z-widget-group">
			<span class="z-widget-label">v = {(beta * 100).toFixed(0)}% c (γ={gamma.toFixed(2)})</span>
			<input type="range" min="0" max="0.9" step="0.05" bind:value={beta} />
		</label>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 640 275" class="z-widget-svg">
			<!-- Линейка дистанции от Земли до звезды -->
			<line
				x1={earthX}
				y1="226"
				x2={starX}
				y2="226"
				stroke="var(--w-text-dim)"
				stroke-dasharray="4 4"
			/>
			<text
				x={CENTER_X}
				y="248"
				fill="var(--w-text-muted)"
				font-size="12"
				text-anchor="middle"
			>
				Путь до звезды: {(10 * (frame === 'earth' ? 1 : scaleFactor)).toFixed(1)} св. лет
			</text>

			<!-- Земля слева (сжимается по горизонтали при взгляде из звездолёта) -->
			<g transform="translate({earthX}, 135) scale({frame === 'ship' ? scaleFactor : 1}, 1)">
				<circle r="38" fill="var(--w-bg-card)" stroke="var(--w-accent-cold)" stroke-width="2.5" />
				<path d="M -20 -12 Q -4 -20 9 -7 T 22 14" fill="none" stroke="var(--w-accent-cold)" stroke-width="2.2" />
				<text y="55" fill="var(--w-accent-cold)" font-size="11.5" font-weight="700" text-anchor="middle">
					Земля
				</text>
			</g>

			<!-- Целевая звезда справа -->
			<g transform="translate({starX}, 135) scale({frame === 'ship' ? scaleFactor : 1}, 1)">
				<circle r="18" fill="var(--w-accent)" opacity="0.25" />
				<circle r="8.5" fill="var(--w-accent)" />
				<text y="36" fill="var(--w-accent)" font-size="11.5" font-weight="700" text-anchor="middle">
					Звезда
				</text>
			</g>

			<!-- Звездолёт с космонавтом строго по центру (сжимается при взгляде с Земли) -->
			<g transform="translate({CENTER_X}, 112) scale({frame === 'earth' ? scaleFactor : 1}, 1)">
				<!-- Корпус капсулы -->
				<rect
					x="-72"
					y="-86"
					width="144"
					height="152"
					rx="22"
					fill="var(--w-bg-card)"
					stroke="var(--w-accent)"
					stroke-width="2.5"
				/>
				<!-- Сопло двигателя слева -->
				<polygon points="-72,-28 -92,-40 -92,16 -72,4" fill="var(--w-border-control)" />
				{#if beta > 0}
					<polygon points="-92,-30 -120,-12 -92,6" fill="var(--w-accent)" opacity="0.85" />
				{/if}

				<!-- Увеличенный портрет космонавта в иллюминаторе -->
				<clipPath id="porthole-clip">
					<circle cx="0" cy="-14" r="56" />
				</clipPath>

				<g clip-path="url(#porthole-clip)">
					{#if imgSrc}
						<image
							href={imgSrc}
							x="-60"
							y="-74"
							width="120"
							height="120"
							preserveAspectRatio="xMidYMid slice"
						/>
					{:else}
						<!-- Запасной силуэт скафандра -->
						<circle cx="0" cy="-14" r="56" fill="var(--w-bg-stage)" />
						<circle cx="0" cy="-22" r="20" fill="var(--w-text-muted)" />
						<path d="M -34 36 C -34 8, 34 8, 34 36 Z" fill="var(--w-accent-cold)" />
					{/if}
				</g>
				<circle cx="0" cy="-14" r="56" fill="none" stroke="var(--w-text-dim)" stroke-width="2" />

				<text y="84" fill="var(--w-text-main)" font-size="11.5" font-weight="700" text-anchor="middle">
					{frame === 'earth' ? `Сжат в ${gamma.toFixed(2)}×` : 'Нормальные пропорции'}
				</text>
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if frame === 'earth'}
				С Земли путь до звезды нормальный (10 св. лет), а ракета с космонавтом <b>сплющена вдоль полёта</b>.
			{:else}
				Внутри ракеты космонавт <b>не сжат</b>, зато вся Вселенная вместе с путём до звезды сжалась в <b>{gamma.toFixed(2)} раза</b>.
			{/if}
		</span>
	</div>
</div>

<style lang="scss">
	input[type='range'] {
		accent-color: var(--w-accent);
		width: 110px;
		cursor: pointer;
	}
</style>
