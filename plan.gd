##row is 1xn components as floats

##recipes are 2d array where row is a recipe, and col is either 0 for not used, negative for  consumption, or positive for generation.
#Units in mass/second

#Always retain a buffer 
#output is a 1d array that holds current "mixing bowl" state that can be read back whenever.
#We want to avoid copies as much as possible
#When calling, pass push constant with user change and the delta time.
