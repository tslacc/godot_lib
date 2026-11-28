Collection of some potentially useful schemes.

Sky shader supports two DirectionalLights simulating the relative angles of the sun and moon, respectively. Colors for day and night, as well as transitional periods, can be configured through uniforms. 
Additionally supports a simple halo-based rainbow render.
Masks is an includeable header defining 0-centered linear and atan-based ramping methods for thresholding.
RecipeTrees is a tree-based implementation of a chemically-inspired reaction system. Given a defined list of n "elements", this RecipeTree system enforces the existence of n (ideally n-1) trees.
 Each tree represents a combination of "elements", and a valid root-to-leaf pathing represents one reaction.
 Each tree has strict ordering rules. The root must be the smallest element by enum type, and each subsequent child node must also be sorted left-to-right among its siblings.
 
