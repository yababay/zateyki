<script>
	import '#lib/styles/widget.scss'
</script>

<div class="z-widget">
	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 235"
			aria-label="Паспорт одной молекулы: три координаты положения и три проекции импульса"
		>
			<defs>
				<marker
					id="arrow-r"
					viewBox="0 0 10 10"
					refX="7"
					refY="5"
					markerWidth="6"
					markerHeight="6"
					orient="auto-start-reverse"
				>
					<path d="M 0 1.5 L 8 5 L 0 8.5 z" fill="var(--w-accent-cold)" />
				</marker>
				<marker
					id="arrow-p"
					viewBox="0 0 10 10"
					refX="7"
					refY="5"
					markerWidth="6"
					markerHeight="6"
					orient="auto-start-reverse"
				>
					<path d="M 0 1.5 L 8 5 L 0 8.5 z" fill="var(--w-accent)" />
				</marker>
				<marker
					id="arrow-axis"
					viewBox="0 0 10 10"
					refX="7"
					refY="5"
					markerWidth="5"
					markerHeight="5"
					orient="auto-start-reverse"
				>
					<path d="M 0 2 L 8 5 L 0 8 z" fill="var(--w-text-dim)" />
				</marker>
			</defs>

			<!-- ЛЕВАЯ ЧАСТЬ: Координаты положения (x, y, z) -->
			<text
				x="145"
				y="22"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Где находится? (3 координаты)
			</text>

			<!-- Оси X, Y, Z -->
			<g transform="translate(95, 138)">
				<!-- Z (вверх) -->
				<line
					x1="0"
					y1="0"
					x2="0"
					y2="-85"
					stroke="var(--w-text-dim)"
					stroke-width="1.2"
					marker-end="url(#arrow-axis)"
				/>
				<text x="-10" y="-82" fill="var(--w-text-muted)" font-size="8.5" font-weight="700">z</text>

				<!-- Y (вправо) -->
				<line
					x1="0"
					y1="0"
					x2="95"
					y2="0"
					stroke="var(--w-text-dim)"
					stroke-width="1.2"
					marker-end="url(#arrow-axis)"
				/>
				<text x="98" y="3" fill="var(--w-text-muted)" font-size="8.5" font-weight="700">y</text>

				<!-- X (вперёд-влево в изометрии) -->
				<line
					x1="0"
					y1="0"
					x2="-45"
					y2="38"
					stroke="var(--w-text-dim)"
					stroke-width="1.2"
					marker-end="url(#arrow-axis)"
				/>
				<text x="-55" y="45" fill="var(--w-text-muted)" font-size="8.5" font-weight="700">x</text>

				<!-- Пунктирный параллелепипед проекций -->
				<polygon
					points="0,0 62,0 38,20 -24,20"
					fill="rgba(56, 189, 248, 0.06)"
					stroke="var(--w-border-control)"
					stroke-width="0.9"
					stroke-dasharray="2.5,2.5"
				/>
				<line
					x1="38"
					y1="20"
					x2="38"
					y2="-46"
					stroke="var(--w-accent-cold)"
					stroke-width="1"
					stroke-dasharray="2.5,2.5"
				/>
				<line
					x1="0"
					y1="-66"
					x2="38"
					y2="-46"
					stroke="var(--w-border-control)"
					stroke-width="0.9"
					stroke-dasharray="2.5,2.5"
				/>

				<!-- Вектор положения r -->
				<line
					x1="0"
					y1="0"
					x2="35"
					y2="-43"
					stroke="var(--w-accent-cold)"
					stroke-width="2"
					marker-end="url(#arrow-r)"
				/>
				<text x="10" y="-28" fill="var(--w-accent-cold)" font-size="9.5" font-weight="700">r</text>

				<!-- Сама молекула -->
				<circle cx="38" cy="-46" r="5" fill="var(--w-accent-cold)" />
				<circle cx="38" cy="-46" r="8.5" fill="none" stroke="var(--w-accent-cold)" stroke-width="0.8" opacity="0.5" />
			</g>

			<!-- Плашка-формула под левым блоком -->
			<rect
				x="55"
				y="192"
				width="180"
				height="24"
				rx="5"
				fill="rgba(56, 189, 248, 0.1)"
				stroke="var(--w-accent-cold)"
				stroke-width="0.8"
			/>
			<text
				x="145"
				y="207"
				text-anchor="middle"
				fill="var(--w-accent-cold)"
				font-size="9"
				font-weight="700"
			>
				Положение: ( x,  y,  z )
			</text>

			<!-- Разделитель / Плюс в центре -->
			<line
				x1="290"
				y1="36"
				x2="290"
				y2="178"
				stroke="var(--w-border-subtle)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>
			<circle cx="290" cy="204" r="11" fill="var(--w-bg-card)" stroke="var(--w-border-control)" stroke-width="1" />
			<text x="290" y="208" text-anchor="middle" fill="var(--w-text-main)" font-size="11" font-weight="700">
				+
			</text>

			<!-- ПРАВАЯ ЧАСТЬ: Проекции импульса (px, py, pz) -->
			<text
				x="435"
				y="22"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Куда и как быстро летит? (3 числа)
			</text>

			<g transform="translate(425, 112)">
				<!-- Вспомогательные оси импульсов -->
				<line x1="-55" y1="0" x2="75" y2="0" stroke="var(--w-border-subtle)" stroke-width="1" />
				<line x1="0" y1="55" x2="0" y2="-65" stroke="var(--w-border-subtle)" stroke-width="1" />
				<line x1="35" y1="-30" x2="-40" y2="34" stroke="var(--w-border-subtle)" stroke-width="1" />

				<!-- Проекции импульса на три оси -->
				<line
					x1="0"
					y1="0"
					x2="-24"
					y2="20"
					stroke="var(--w-accent)"
					stroke-width="1.5"
					opacity="0.75"
					marker-end="url(#arrow-p)"
				/>
				<text x="-37" y="24" fill="var(--w-accent)" font-size="8.2">pₓ</text>

				<line
					x1="0"
					y1="0"
					x2="52"
					y2="0"
					stroke="var(--w-accent)"
					stroke-width="1.5"
					opacity="0.75"
					marker-end="url(#arrow-p)"
				/>
				<text x="57" y="4" fill="var(--w-accent)" font-size="8.2">pᵧ</text>

				<line
					x1="0"
					y1="0"
					x2="0"
					y2="-46"
					stroke="var(--w-accent)"
					stroke-width="1.5"
					opacity="0.75"
					marker-end="url(#arrow-p)"
				/>
				<text x="-13" y="-45" fill="var(--w-accent)" font-size="8.2">p₂</text>

				<!-- Пунктир сборки полного вектора p -->
				<line
					x1="52"
					y1="0"
					x2="28"
					y2="-26"
					stroke="var(--w-accent)"
					stroke-width="0.9"
					stroke-dasharray="2.5,2.5"
				/>
				<line
					x1="0"
					y1="-46"
					x2="28"
					y2="-26"
					stroke="var(--w-accent)"
					stroke-width="0.9"
					stroke-dasharray="2.5,2.5"
				/>

				<!-- Полный вектор импульса p -->
				<line
					x1="0"
					y1="0"
					x2="26"
					y2="-24"
					stroke="var(--w-accent)"
					stroke-width="2.3"
					marker-end="url(#arrow-p)"
				/>
				<text x="33" y="-28" fill="var(--w-accent)" font-size="10" font-weight="700">p</text>

				<!-- Молекула в центре -->
				<circle cx="0" cy="0" r="5.5" fill="var(--w-text-main)" />
				<circle cx="0" cy="0" r="3" fill="var(--w-accent)" />
			</g>

			<!-- Плашка-формула под правым блоком -->
			<rect
				x="345"
				y="192"
				width="180"
				height="24"
				rx="5"
				fill="rgba(245, 158, 11, 0.1)"
				stroke="var(--w-accent)"
				stroke-width="0.8"
			/>
			<text
				x="435"
				y="207"
				text-anchor="middle"
				fill="var(--w-accent)"
				font-size="9"
				font-weight="700"
			>
				Импульс: ( pₓ,  pᵧ,  p₂ )
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Паспорт одной молекулы = 6 чисел.</b> 
		</div>
	</div>
</div>
