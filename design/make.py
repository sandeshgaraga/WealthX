# Builds the MoneyQuest logo: a coin with an M-shaped mountain and a flag on its summit.
defs='''<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#5cc3ff"/><stop offset=".45" stop-color="#1478d8"/><stop offset="1" stop-color="#00337c"/></linearGradient>
<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#ffffff"/><stop offset="1" stop-color="#8fd3fb"/></linearGradient>
<linearGradient id="face" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#35b1ff"/><stop offset="1" stop-color="#0a5cb8"/></linearGradient>
<linearGradient id="m" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#ffffff"/><stop offset="1" stop-color="#d3efff"/></linearGradient>
<clipPath id="c"><circle cx="512" cy="512" r="278"/></clipPath></defs>'''
bg='''<rect width="1024" height="1024" fill="url(#bg)"/>
<path d="M0 760C190 660 330 720 520 800S860 900 1024 760V1024H0Z" fill="#00337c" opacity=".3"/>
<path d="M0 880C240 790 420 860 610 920S900 970 1024 900V1024H0Z" fill="#001f52" opacity=".35"/>'''
coin='''<path d="M512 166a346 346 0 0 1 346 346v26a346 346 0 0 1-692 0v-26a346 346 0 0 1 346-346Z" fill="#00245c" opacity=".55"/>
<circle cx="512" cy="512" r="346" fill="url(#rim)"/>
<circle cx="512" cy="512" r="278" fill="url(#face)"/>
<g clip-path="url(#c)">
<path d="M200 820 396 470 494 618 612 372 840 820Z" fill="url(#m)" stroke="url(#m)" stroke-width="36" stroke-linejoin="round"/>
<path d="M396 640 300 830H500ZM612 600 520 830H716Z" fill="#0a5cb8" stroke="#0a5cb8" stroke-width="20" stroke-linejoin="round"/>
</g>
<path d="M612 380V262" stroke="#fff" stroke-width="22" stroke-linecap="round"/>
<path d="M612 262 694 294 612 328Z" fill="#fff" stroke="#fff" stroke-width="14" stroke-linejoin="round"/>'''
w='<svg xmlns="http://www.w3.org/2000/svg" viewBox="{}">{}</svg>'
import pathlib
here=pathlib.Path(__file__).parent
(here/'icon.svg').write_text(w.format('0 0 1024 1024',defs+bg+coin))
(here/'mark.svg').write_text(w.format('156 156 712 740',defs+coin))
