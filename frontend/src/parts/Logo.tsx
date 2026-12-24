import { Themed } from './Themed.tsx';

interface LogoProps {
    width: number;
    alt: string;
}

const Drawing = ({ file, width, alt }: LogoProps & { file: string }) =>
    <img src={`/images/${file}.svg`} width={width} height={Math.round(width * 91 / 111)} alt={alt} />;

/** The company's logo, in its own blue whatever the theme. The drawing's file is the one place that has the colour. */
export const Logo = (props: LogoProps) => <Drawing file="vector-ducky" {...props} />;

/** The logo as the mark beside the site's name: white in the dark theme. */
export const ThemedLogo = (props: LogoProps) =>
    <Themed light={<Logo {...props} />} dark={<Drawing file="vector-ducky-light" {...props} />} />;
